import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/app_colors.dart';
import '../../models/patrimoine/patrimoine_category.dart';
import '../../models/source_item.dart';
import '../../models/bank.dart';
import '../../services/patrimoine_wizard_service.dart';
import '../../bdd/user_liquidity_account_table.dart';
import '../../bdd/user_savings_account_table.dart';
import '../../bdd/user_investment_account_table.dart';
import '../../bdd/liquidity_source_table.dart';
import '../../bdd/savings_source_table.dart';
import '../../bdd/investment_source_table.dart';

class AddPatrimoineWizard extends StatefulWidget {
  const AddPatrimoineWizard({super.key});

  @override
  State<AddPatrimoineWizard> createState() => _AddPatrimoineWizardState();
}

class _AddPatrimoineWizardState extends State<AddPatrimoineWizard> {
  final PatrimoineWizardService _wizardService = PatrimoineWizardService();
  final TextEditingController _searchController = TextEditingController();

  // Étapes du wizard
  int currentStep = 0;

  // État du wizard
  bool isLoading = true;
  bool isSaving = false;

  // Comptes existants pour les restrictions (griser au lieu de cacher)
  Set<int> _existingLiquidityBankIds = {};
  Set<String> _existingSavingsNames = {};
  Set<String> _existingInvestmentNames = {};

  // Étape 1 : Catégories
  List<PatrimoineCategory> categories = [];
  PatrimoineCategory? selectedCategory;

  // Étape 2 : Sources
  List<SourceItem> sources = [];
  SourceItem? selectedSource;

  // Étape 3 : Banques
  List<Bank> banks = [];
  List<Bank> filteredBanks = [];
  Bank? selectedBank;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _fetchExistingAccounts();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchExistingAccounts() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final liqRes = await Supabase.instance.client
          .from('user_liquidity_account')
          .select('liquidity_source:liquidity_source_id(bank_id)')
          .eq('user_id', user.id);

      Set<int> liqBanks = {};
      for (final item in liqRes) {
        final src = item['liquidity_source'] as Map<String, dynamic>?;
        final bankId = src?['bank_id'] as int?;
        if (bankId != null) liqBanks.add(bankId);
      }

      final savRes = await Supabase.instance.client
          .from(UserSavingsAccountTable.tableName)
          .select(
              'savings_source:savings_source_id(savings_category:savings_category_id(name))')
          .eq('user_id', user.id);

      Set<String> savNames = {};
      for (final item in savRes) {
        final src = item['savings_source'] as Map<String, dynamic>?;
        final cat = src?['savings_category'] as Map<String, dynamic>?;
        final name = (cat?['name'] as String? ?? '').toLowerCase();
        savNames.add(name);
      }

      final invRes = await Supabase.instance.client
          .from(UserInvestmentAccountTable.tableName)
          .select(
              'investment_source:investment_source_id(investment_category:investment_category_id(name))')
          .eq('user_id', user.id);

      Set<String> invNames = {};
      for (final item in invRes) {
        final src = item['investment_source'] as Map<String, dynamic>?;
        final cat = src?['investment_category'] as Map<String, dynamic>?;
        final name = (cat?['name'] as String? ?? '').toLowerCase();
        invNames.add(name);
      }

      if (mounted) {
        setState(() {
          _existingLiquidityBankIds = liqBanks;
          _existingSavingsNames = savNames;
          _existingInvestmentNames = invNames;
        });
      }
    } catch (e) {
      debugPrint("Erreur fetch existing accounts: $e");
    }
  }

  void _onSearchChanged() {
    setState(() {
      filteredBanks = banks
          .where(
            (bank) => bank.name.toLowerCase().contains(
                  _searchController.text.toLowerCase(),
                ),
          )
          .toList();
    });
  }

  Future<void> _loadCategories() async {
    setState(() => isLoading = true);
    try {
      final loadedCategories = await _wizardService.getPatrimoineCategories();
      setState(() {
        categories = loadedCategories;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadSourcesForCategory(PatrimoineCategory category) async {
    setState(() => isLoading = true);
    try {
      debugPrint('Chargement des sources pour la catégorie: ${category.name}');
      final loadedSources = await _wizardService.getSourcesForCategory(
        category,
      );

      if (loadedSources.isEmpty) {
        _showError('Aucun type de compte trouvé pour cette catégorie.');
        setState(() => isLoading = false);
        return;
      }

      setState(() {
        sources = loadedSources;
        selectedSource = null;
        isLoading = false;
        currentStep = 1;
      });
    } catch (e) {
      debugPrint('Erreur _loadSourcesForCategory: $e');
      _showError('Erreur de chargement: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadBanksForSource(SourceItem source) async {
    if (source.type == 'real_estate') {
      setState(() {
        selectedSource = source;
        selectedBank = null;
        currentStep = 2;
      });
      return;
    }

    setState(() => isLoading = true);
    try {
      final loadedBanks = await _loadBanksBySourceType(source);
      loadedBanks.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

      setState(() {
        banks = loadedBanks;
        filteredBanks = loadedBanks;
        selectedBank = null;
        isLoading = false;
        currentStep = 2;
      });
    } catch (e) {
      setState(() => isLoading = false);
      _showError('Erreur chargement des banques: $e');
    }
  }

  Future<List<Bank>> _loadBanksBySourceType(SourceItem source) async {
    if (selectedCategory == null) return [];
    if (source.type == 'liquidity') {
      return await _wizardService.getAllBanksForLiquiditySource(
        categoryId: selectedCategory!.id,
        liquidityCategoryId: source.id,
      );
    } else if (source.type == 'savings') {
      return await _wizardService.getBanksForSavingsSource(
        categoryId: selectedCategory!.id,
        savingsCategoryId: source.id,
      );
    } else if (source.type == 'investment') {
      return await _wizardService.getBanksForInvestmentSource(
        categoryId: selectedCategory!.id,
        investmentCategoryId: source.id,
      );
    }
    return [];
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _showSuccess(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _savePatrimoine() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _showError('Utilisateur non connecté');
      return;
    }

    setState(() => isSaving = true);

    try {
      if (selectedSource!.type == 'liquidity') {
        final existing = await Supabase.instance.client
            .from(LiquiditySourceTable.tableName)
            .select('id')
            .eq('bank_id', selectedBank!.id)
            .eq('category_id', selectedCategory!.id)
            .eq('liquidity_category_id', selectedSource!.id)
            .maybeSingle();

        if (existing != null) {
          await Supabase.instance.client
              .from(UserLiquidityAccountTable.tableName)
              .insert({
            'user_id': user.id,
            'liquidity_source_id': existing['id'],
            'amount': 0,
          });
        }
      } else if (selectedSource!.type == 'savings') {
        final existing = await Supabase.instance.client
            .from(SavingsSourceTable.tableName)
            .select('id')
            .eq('bank_id', selectedBank!.id)
            .eq('category_id', selectedCategory!.id)
            .eq('savings_category_id', selectedSource!.id)
            .maybeSingle();

        if (existing != null) {
          await Supabase.instance.client
              .from(UserSavingsAccountTable.tableName)
              .insert({
            'user_id': user.id,
            'savings_source_id': existing['id'],
            'principal': 0,
            'interest': 0,
          });
        }
      } else if (selectedSource!.type == 'investment') {
        final existing = await Supabase.instance.client
            .from(InvestmentSourceTable.tableName)
            .select('id')
            .eq('bank_id', selectedBank!.id)
            .eq('category_id', selectedCategory!.id)
            .eq('investment_category_id', selectedSource!.id)
            .maybeSingle();

        if (existing != null) {
          await Supabase.instance.client
              .from(UserInvestmentAccountTable.tableName)
              .insert({
            'user_id': user.id,
            'investment_source_id': existing['id'],
            'total_contribution': 0,
            'cash_balance': 0,
            'amount': 0,
          });
        }
      } else if (selectedSource!.type == 'real_estate') {
        await Supabase.instance.client.from('user_real_estate_asset').insert({
          'user_id': user.id,
          'category_id': selectedSource!.id,
          'label': _searchController.text.trim().isNotEmpty
              ? _searchController.text.trim()
              : selectedSource!.name,
          'amount': 0,
        });
      }

      setState(() => isSaving = false);
      _showSuccess('Compte ajouté avec succès !');
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      setState(() => isSaving = false);
      _showError('Erreur lors de l\'ajout : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          // Drag handle & Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (currentStep > 0)
                  IconButton(
                    onPressed: () {
                      setState(() {
                        currentStep--;
                        if (currentStep == 0) selectedCategory = null;
                        if (currentStep == 1) selectedSource = null;
                      });
                    },
                    icon:
                        const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  )
                else
                  const SizedBox(width: 32),
                Text(
                  _getTitleForStep(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 22),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Content
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: _buildCurrentStepView(),
                  ),
          ),

          // Footer / Navigation
          if (currentStep == 2 && selectedSource?.type == 'real_estate')
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isSaving ? null : _savePatrimoine,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D71EE),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "Ajouter le bien",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _getTitleForStep() {
    switch (currentStep) {
      case 0:
        return "Sélectionnez la catégorie";
      case 1:
        return "Type de compte";
      case 2:
        return selectedSource?.type == 'real_estate'
            ? "Nom du bien"
            : "Choisissez la banque";
      default:
        return "Ajouter un compte";
    }
  }

  Widget _buildCurrentStepView() {
    switch (currentStep) {
      case 0:
        return _buildCategoryList();
      case 1:
        return _buildSourceList(context);
      case 2:
        if (selectedSource?.type == 'real_estate') {
          return _buildRealEstateInput();
        }
        return _buildBankSearchableList(context);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCategoryList() {
    return ListView.separated(
      itemCount: categories.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final category = categories[index];
        final bool isSelected = selectedCategory?.id == category.id;

        IconData icon = Icons.account_balance_wallet_rounded;
        Color color = AppCategoryColors.savings;
        String label = category.label;

        final nameLower = category.name.toLowerCase();
        if (nameLower.contains('cash') || nameLower.contains('liquidity')) {
          icon = Icons.euro_rounded;
          color = AppCategoryColors.liquidity;
        } else if (nameLower.contains('saving')) {
          icon = Icons.savings_rounded;
          color = AppCategoryColors.savings;
        } else if (nameLower.contains('investment')) {
          icon = Icons.trending_up_rounded;
          color = AppCategoryColors.investment;
        } else if (category.name == 'RealEstate' ||
            nameLower.contains('real')) {
          icon = Icons.home_work_rounded;
          color = AppCategoryColors.realEstate;
          label = "Immobilier";
        }

        return _buildSelectionCard(
          context,
          title: label,
          icon: icon,
          color: color,
          isSelected: isSelected,
          onTap: () {
            setState(() => selectedCategory = category);
            _loadSourcesForCategory(category);
          },
        );
      },
    );
  }

  Widget _buildSourceList(BuildContext context) {
    return ListView.separated(
      itemCount: sources.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final source = sources[index];
        final bool isSelected = selectedSource?.id == source.id;
        final String nameLower = source.name.toLowerCase();

        bool isEnabled = true;
        String? subtitle;

        if (nameLower.contains('livret a') &&
            _existingSavingsNames.any((n) => n.contains('livret a'))) {
          isEnabled = false;
          subtitle = "Déjà possédé (un seul autorisé)";
        } else if ((nameLower.contains('ldds') || nameLower.contains('ldd')) &&
            _existingSavingsNames.any(
              (n) => n.contains('ldds') || n.contains('ldd'),
            )) {
          isEnabled = false;
          subtitle = "Déjà possédé (un seul autorisé)";
        } else if (nameLower.contains('pea') &&
            _existingInvestmentNames.any((n) => n.contains('pea'))) {
          isEnabled = false;
          subtitle = "Déjà possédé (un seul autorisé)";
        }

        IconData fallbackIcon = Icons.account_balance_wallet_rounded;
        Color fallbackColor = AppCategoryColors.savings;
        if (source.type == 'liquidity') {
          fallbackIcon = Icons.euro_rounded;
          fallbackColor = AppCategoryColors.liquidity;
        } else if (source.type == 'savings') {
          fallbackIcon = Icons.savings_rounded;
          fallbackColor = AppCategoryColors.savings;
        } else if (source.type == 'investment') {
          fallbackIcon = Icons.trending_up_rounded;
          fallbackColor = AppCategoryColors.investment;
        } else if (source.type == 'real_estate') {
          fallbackColor = AppCategoryColors.realEstate;
          if (nameLower.contains('principale')) {
            fallbackIcon = Icons.home_rounded;
          } else if (nameLower.contains('secondaire')) {
            fallbackIcon = Icons.beach_access_rounded;
          } else if (nameLower.contains('locatif')) {
            fallbackIcon = Icons.apartment_rounded;
          } else if (nameLower.contains('caution')) {
            fallbackIcon = Icons.security_rounded;
          } else {
            fallbackIcon = Icons.home_work_rounded;
          }
        }

        return _buildSelectionTile(
          context,
          title: source.name,
          isSelected: isSelected,
          enabled: isEnabled,
          subtitle: subtitle,
          fallbackIcon: fallbackIcon,
          fallbackColor: fallbackColor,
          logoUrl: "",
          onTap: isEnabled
              ? () {
                  setState(() => selectedSource = source);
                  _loadBanksForSource(source);
                }
              : () {},
        );
      },
    );
  }

  Widget _buildBankSearchableList(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        TextField(
          controller: _searchController,
          style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
          decoration: InputDecoration(
            hintText: "Rechercher une banque...",
            hintStyle: TextStyle(
              color: isDark ? Colors.white24 : Colors.black26,
            ),
            prefixIcon: Icon(
              Icons.search,
              color: isDark ? Colors.white24 : Colors.black26,
            ),
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.03),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: filteredBanks.isEmpty
              ? Center(
                  child: Text(
                    "Aucune banque trouvée",
                    style: TextStyle(
                      color: isDark ? Colors.white54 : Colors.black26,
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: filteredBanks.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final bank = filteredBanks[index];
                    final bool isSelected = selectedBank?.id == bank.id;

                    bool isEnabled = true;
                    String? subtitle;

                    if (selectedSource?.type == 'liquidity' &&
                        _existingLiquidityBankIds.contains(bank.id)) {
                      isEnabled = false;
                      subtitle =
                          "Compte courant déjà existant dans cette banque";
                    }

                    IconData fallbackIcon = Icons.account_balance;
                    Color fallbackColor = Colors.blue;
                    if (selectedSource?.type == 'liquidity') {
                      fallbackIcon = Icons.euro_rounded;
                      fallbackColor = Colors.amber;
                    } else if (selectedSource?.type == 'savings') {
                      fallbackIcon = Icons.savings_rounded;
                      fallbackColor = Colors.blue;
                    } else if (selectedSource?.type == 'investment') {
                      fallbackIcon = Icons.trending_up_rounded;
                      fallbackColor = Colors.purple;
                    }

                    return _buildSelectionTile(
                      context,
                      title: bank.name,
                      isSelected: isSelected,
                      compact: true,
                      logoUrl: bank.logoUrl,
                      enabled: isEnabled,
                      subtitle: subtitle,
                      fallbackIcon: fallbackIcon,
                      fallbackColor: fallbackColor,
                      onTap: isEnabled
                          ? () {
                              setState(() => selectedBank = bank);
                              _savePatrimoine();
                            }
                          : () {},
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRealEstateInput() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Donnez un nom ou un libellé à votre bien :",
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _searchController,
          autofocus: true,
          style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
          decoration: InputDecoration(
            hintText: "Ex: Résidence principale, Studio Lyon...",
            hintStyle: TextStyle(
              color: isDark ? Colors.white24 : Colors.black26,
            ),
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.03),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.02)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color
                : (isDark
                    ? Colors.white12
                    : Colors.black.withValues(alpha: 0.05)),
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: color, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionTile(
    BuildContext context, {
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
    bool compact = false,
    String? logoUrl,
    bool enabled = true,
    String? subtitle,
    IconData fallbackIcon = Icons.account_balance,
    Color fallbackColor = Colors.blue,
  }) {
    const Color colorBlue = Color(0xFF0D71EE);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: compact ? 12 : 16,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? colorBlue.withValues(alpha: 0.1)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.02)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? colorBlue
                  : (isDark
                      ? Colors.white12
                      : Colors.black.withValues(alpha: 0.05)),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: fallbackColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: (logoUrl == null || logoUrl.isEmpty)
                      ? Icon(
                          fallbackIcon,
                          color: fallbackColor,
                          size: 18,
                        )
                      : CachedNetworkImage(
                          imageUrl: logoUrl,
                          fit: BoxFit.contain,
                          placeholder: (context, url) => Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    fallbackColor),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Icon(
                            fallbackIcon,
                            color: fallbackColor,
                            size: 18,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontWeight:
                            isSelected ? FontWeight.w900 : FontWeight.bold,
                        fontSize: compact ? 14 : 16,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.redAccent.withValues(alpha: 0.9),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_circle_rounded,
                    color: colorBlue, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../models/game_models.dart';
import '../services/api_exception.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_background.dart';

/// Static, always-available list of every question a player can ask —
/// browsable by Truth/Dare and then by category tabs. This is the
/// no-AI-required fallback and reference list mentioned in the brief.
class QuestionLibraryScreen extends StatefulWidget {
  const QuestionLibraryScreen({super.key});

  @override
  State<QuestionLibraryScreen> createState() => _QuestionLibraryScreenState();
}

class _QuestionLibraryScreenState extends State<QuestionLibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _typeTabController;
  String? _selectedCategory;

  List<GameQuestion> _questions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _typeTabController = TabController(length: 2, vsync: this);
    _typeTabController.addListener(() {
      if (!_typeTabController.indexIsChanging) _loadQuestions();
    });
    _loadQuestions();
  }

  @override
  void dispose() {
    _typeTabController.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final type = _typeTabController.index == 0 ? QuestionType.truth : QuestionType.dare;
      final results = await ApiService.getQuestions(type: type, category: _selectedCategory);
      setState(() {
        _questions = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e is NetworkUnavailableException ? e.message : 'Could not load questions: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Question Library'),
          bottom: TabBar(
            controller: _typeTabController,
            indicatorColor: AppColors.truthStart,
            labelColor: AppColors.textPrimary,
            unselectedLabelColor: AppColors.textMuted,
            tabs: const [
              Tab(text: 'Truth'),
              Tab(text: 'Dare'),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              _CategoryChips(
                selected: _selectedCategory,
                onSelected: (cat) {
                  setState(() => _selectedCategory = cat);
                  _loadQuestions();
                },
              ),
              const SizedBox(height: 4),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.truthStart, strokeWidth: 2.4),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(FontAwesomeIcons.plugCircleXmark, color: AppColors.textMuted, size: 28),
              const SizedBox(height: 14),
              Text(_error!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 14),
              TextButton(onPressed: _loadQuestions, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_questions.isEmpty) {
      return Center(
        child: Text('No questions in this category yet.', style: Theme.of(context).textTheme.bodyMedium),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: _questions.length,
      itemBuilder: (context, index) {
        final q = _questions[index];
        final gradient = q.type == QuestionType.truth ? AppColors.truthGradient : AppColors.dareGradient;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 4, right: 12),
                width: 8,
                height: 8,
                decoration: BoxDecoration(gradient: gradient, shape: BoxShape.circle),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.text, style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(categoryLabel(q.category), style: Theme.of(context).textTheme.labelSmall),
                        const SizedBox(width: 10),
                        ..._intensityDots(q.intensity),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _intensityDots(int intensity) {
    return List.generate(3, (i) {
      final filled = i < intensity;
      return Padding(
        padding: const EdgeInsets.only(right: 3),
        child: Icon(
          FontAwesomeIcons.solidCircle,
          size: 6,
          color: filled ? AppColors.warning : AppColors.borderSubtle,
        ),
      );
    });
  }
}

class _CategoryChips extends StatelessWidget {
  final String? selected;
  final void Function(String?) onSelected;
  const _CategoryChips({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _chip(context, null, 'All'),
          ...questionCategories.map((c) => _chip(context, c, categoryLabel(c))),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String? value, String label) {
    final isSelected = selected == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onSelected(value),
        selectedColor: AppColors.truthStart.withValues(alpha: 0.25),
        backgroundColor: AppColors.bgSurfaceRaised,
        side: BorderSide(color: isSelected ? AppColors.truthStart : AppColors.borderSubtle),
        labelStyle: TextStyle(
          color: isSelected ? AppColors.textPrimary : AppColors.textMuted,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 13,
        ),
      ),
    );
  }
}

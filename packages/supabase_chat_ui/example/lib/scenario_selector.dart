import 'package:flutter/material.dart';

/// Showcase scenarios that demonstrate different use cases of the chat SDK.
class Scenario {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final Widget Function() builder;

  const Scenario({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.builder,
  });
}

/// Screen to select which scenario to demonstrate.
class ScenarioSelectorScreen extends StatelessWidget {
  final List<Scenario> scenarios;
  final VoidCallback onToggleTheme;

  const ScenarioSelectorScreen({
    super.key,
    required this.scenarios,
    required this.onToggleTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat SDK Showcase'),
        actions: [
          IconButton(
            icon: const Icon(Icons.brightness_6),
            onPressed: onToggleTheme,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(Icons.chat_bubble_outline, size: 64, color: Color(0xFF6366F1)),
                SizedBox(height: 16),
                Text(
                  'Supabase Chat SDK',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Select a scenario to explore different use cases',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          // Scenarios
          ...scenarios.map((scenario) => _ScenarioCard(
                scenario: scenario,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => scenario.builder()),
                ),
              )),
        ],
      ),
    );
  }
}

class _ScenarioCard extends StatelessWidget {
  final Scenario scenario;
  final VoidCallback onTap;

  const _ScenarioCard({
    required this.scenario,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: scenario.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  scenario.icon,
                  color: scenario.color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scenario.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      scenario.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Arrow
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

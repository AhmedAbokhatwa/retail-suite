import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);

/// First screen anyone sees, logged in or not — separates "I'm new
/// here" from "I already have an account" instead of assuming
/// everyone opening the app already has credentials. BACKLOG M-350.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.storefront, size: 72, color: _kGreen),
              const SizedBox(height: 16),
              const Text('Retail Suite', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _kHeading)),
              const SizedBox(height: 4),
              const Text('Run your store simply', style: TextStyle(fontSize: 14, color: _kBody)),
              const SizedBox(height: 40),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _kGreen, minimumSize: const Size.fromHeight(52)),
                onPressed: () => context.push('/create-account'),
                child: const Text('Get Started'),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account?', style: TextStyle(color: _kBody)),
                  TextButton(
                    onPressed: () => context.push('/login'),
                    child: const Text('Log in'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

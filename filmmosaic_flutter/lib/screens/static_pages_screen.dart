import 'package:flutter/material.dart';

class StaticPagesScreen extends StatelessWidget {
  const StaticPagesScreen({
    super.key,
    required this.page,
  });

  final StaticPage page;

  @override
  Widget build(BuildContext context) {
    final data = _content[page]!;

    return Scaffold(
      appBar: AppBar(title: Text(data.title)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: const Color(0xFF12121A),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.title, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 18),
                    Text(
                      data.body,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Colors.white.withOpacity(0.82),
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum StaticPage {
  about,
  contact,
  terms,
  privacy,
}

class _StaticPageContent {
  const _StaticPageContent({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;
}

const _content = {
  StaticPage.about: _StaticPageContent(
    title: 'About FilmMosaic',
    body:
        'FilmMosaic is a movie streaming-style academic project. It combines a Flutter web/mobile frontend, a .NET backend, SQL Server, Identity authentication, OMDb movie metadata, role-based administration, and user-focused discovery features.',
  ),
  StaticPage.contact: _StaticPageContent(
    title: 'Contact',
    body:
        'For academic purposes, contact the FilmMosaic project team through the institutional email or project repository. This page can later be connected to a real contact form.',
  ),
  StaticPage.terms: _StaticPageContent(
    title: 'Terms and Conditions',
    body:
        'This prototype is intended for educational use. Movie metadata is retrieved from OMDb. Any streaming content, subscriptions, and account features are demonstration features unless connected to real licensed content and services.',
  ),
  StaticPage.privacy: _StaticPageContent(
    title: 'Privacy Policy',
    body:
        'FilmMosaic stores account data, catalog interactions, favorites, watch later items, and viewing history in SQL Server for project functionality. In a production system, this page should describe data retention, deletion, user rights, cookies, analytics, and security measures.',
  ),
};

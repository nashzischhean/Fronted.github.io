import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_finder_app/data/models/company_model.dart';
import 'package:job_finder_app/ui/widgets/category_icon.dart';

void main() {
  test('category icons follow their meaning rather than list position', () {
    const categories = [
      CategoryModel(id: 1, name: 'BANK', slug: 'bank'),
      CategoryModel(id: 2, name: 'Chef', slug: 'chef'),
      CategoryModel(
        id: 3,
        name: 'Information Technology',
        slug: 'information-technology',
      ),
      CategoryModel(id: 4, name: 'Model', slug: 'model'),
      CategoryModel(id: 5, name: 'NGO & Development', slug: 'ngo-development'),
      CategoryModel(id: 6, name: 'Sales & Marketing', slug: 'sales-marketing'),
    ];
    expect(categories.map(categoryIcon), [
      Icons.account_balance_outlined,
      Icons.soup_kitchen_outlined,
      Icons.computer_outlined,
      Icons.checkroom_outlined,
      Icons.volunteer_activism_outlined,
      Icons.campaign_outlined,
    ]);
    expect(
      categories.reversed.map(categoryIcon),
      categories.map(categoryIcon).toList().reversed,
    );
  });

  test(
    'uses a known server icon or a neutral fallback for other categories',
    () {
      expect(
        categoryIcon(
          const CategoryModel(
            id: 1,
            name: 'Other',
            slug: 'other',
            icon: 'school',
          ),
        ),
        Icons.school_outlined,
      );
      expect(
        categoryIcon(const CategoryModel(id: 2, name: 'Other', slug: 'other')),
        Icons.work_outline_rounded,
      );
    },
  );
}

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../app_mode.dart';
import '../screens/dashboard_screen.dart';
import '../screens/inventory_screen.dart';
import '../screens/sales_screen.dart';
import '../screens/rentals_screen.dart';
import '../screens/expenses_screen.dart';


class AppDrawer extends StatelessWidget {

  const AppDrawer({super.key});


  @override
  Widget build(BuildContext context) {

    return Drawer(

      child: ValueListenableBuilder<bool>(
        valueListenable: AppMode.isRental,
        builder: (context, isRental, _) {
          return Column(

        children: [

          Container(

            height: 180,

            width: double.infinity,

            decoration: const BoxDecoration(
              color: AppColors.primary,

              borderRadius: BorderRadius.only(
                bottomRight: Radius.circular(35),
              ),
            ),


            child: const Column(

              mainAxisAlignment:
                  MainAxisAlignment.center,

              children: [

                Icon(
                  Icons.two_wheeler,
                  size: 60,
                  color: Colors.white,
                ),


                SizedBox(height: 10),


                Text(
                  "Bike Mate ERP",

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

              ],
            ),
          ),



          ListTile(

            leading: const Icon(
              Icons.dashboard,
            ),

            title: const Text(
              "Dashboard",
            ),

            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const DashboardScreen()),
              );
            },
          ),



          ListTile(

            leading: const Icon(
              Icons.inventory,
            ),

            title: const Text(
              "Inventory",
            ),

            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const InventoryScreen()),
              );
            },
          ),



          ListTile(

            leading: Icon(
              isRental ? Icons.key : Icons.sell,
            ),

            title: Text(
              isRental ? "Rentals" : "Sales",
            ),

            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      isRental ? const RentalsScreen() : const SalesScreen(),
                ),
              );
            },
          ),



          ListTile(

            leading: const Icon(
              Icons.money,
            ),

            title: const Text(
              "Expenses",
            ),

            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ExpensesScreen()),
              );
            },
          ),


        ],
          );
        },
      ),
    );
  }
}
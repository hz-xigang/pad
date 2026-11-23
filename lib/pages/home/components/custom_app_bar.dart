import 'package:flutter/material.dart';

import '../../../app_routes.dart';
import '../../../provider/TokenProvider.dart';
import '../../../util/app_update_service.dart';

class CustomAppBar extends StatelessWidget {
  const CustomAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: TokenProvider.getLoginUser(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return AppBar(
            title: const Text("加载中..."),
          );
        }

        if (snapshot.hasError) {
          return AppBar(
            title: const Text("获取用户失败"),
          );
        }

        final loginUser = snapshot.data;

        return  Container(
          decoration: const BoxDecoration(
            color: Color(0xFF2C3E50),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3D63F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(
                          Icons.label,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        '标签打印管理系统',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Text(
                        '当前账号：',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.content_paste, color: Colors.white),
                        onPressed: () {},
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        child:  Row(
                          children: [
                            Text(
                             "${ loginUser?.realName}",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_drop_down, color: Colors.white),
                          ],
                        ),
                        onSelected: (value) {
                          if (value == 'check_update') {
                            AppUpdateService.checkAndUpdate(context);
                          } else if (value == 'logout') {
                            Navigator.pushReplacementNamed(
                              context,
                              AppRoutes.login,
                            );
                          }
                        },
                        itemBuilder: (BuildContext context) => [
                          const PopupMenuItem<String>(
                            value: 'check_update',
                            child: Row(
                              children: [
                                Icon(Icons.system_update, size: 18),
                                SizedBox(width: 8),
                                Text('检查更新'),
                              ],
                            ),
                          ),
                          const PopupMenuItem<String>(
                            value: 'logout',
                            child: Row(
                              children: [
                                Icon(Icons.logout, size: 18),
                                SizedBox(width: 8),
                                Text('退出登录'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }


}

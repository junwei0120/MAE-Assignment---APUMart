// ignore_for_file: file_names

import 'package:flutter/material.dart';

class LoginBackground extends StatefulWidget {
  const LoginBackground({super.key});

  @override
  State<LoginBackground> createState() => _LoginBackgroundState();
}

class _LoginBackgroundState extends State<LoginBackground> {
  @override
  Widget build(BuildContext context) {
    return _background(); 
  }

  Widget _circle(double width, Color color) {
    return SizedBox(
      height: 250,
      child: Container(
        width: width,
        height: width,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }

  Widget _background(){
    final theme = Theme.of(context).colorScheme;
    return  Stack(
              children: [
                Positioned(
                  left: -120,
                  top: 100,
                  child: _circle(200, const Color.fromARGB(255, 255, 247, 224)),
                ),
            
                Positioned(
                  right: -80,
                  top: 240,
                  child: Image.asset('assets/intro_cart2.png', width: 200),
                ),
            
                Positioned(
                  left: -20,
                  bottom: -100,
                  child: Stack(
                    children: [
                      _circle(300, const Color(0xFFFFF0C4)),
            
                      Positioned(
                        left: 80,
                        top: 60,
                        child: Text(
                          "Great Products",
                          style: TextStyle(
                            fontSize: 20,
                            color: theme.primaryFixed,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 80,
                        top: 90,
                        child: Text(
                          "Happier People",
                          style: TextStyle(
                            fontSize: 20,
                            color: theme.primaryFixed,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: -120,
                  top: 699,
                  bottom: -20,
                  child: _circle(180, const Color(0xFFD8E7F8)),
                ),
            
                Positioned(
                  right: -120,
                  bottom: -80,
                  child: _circle(180, const Color(0xFFD8E7F8)),
                ),
            
                Positioned(
                  top: 880,
                  left: 250,
                  bottom: -80,
                  child: _circle(180, const Color(0xFFD8E7F8)),
                ),
                  
              
              ],
            );
  }
}

import 'package:flutter/material.dart';

class RegisterBackground extends StatefulWidget {
  const RegisterBackground({super.key});

  @override
  State<RegisterBackground> createState() => _RegisterBackgroundState();
}

class _RegisterBackgroundState extends State<RegisterBackground> {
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
                  left: -150,
                  top: -650,
                  bottom: -20,
                  child: _circle(180, const Color(0xFFD8E7F8)),
                ),
                            
                Positioned(
                  right: -50,
                  top: 250,
                  child: ClipRRect(
                    borderRadius: BorderRadiusGeometry.circular(100),
                    child: Image.asset('assets/register_image.png', width: 200, ),
                  ),
                ),
            
                Positioned(
                  left: 58,
                  bottom: -100,
                  child: Stack(
                    children: [
                      _circle(500, const Color(0xFFFFF0C4)),
            
                      Positioned(
                        left: 120,
                        top: 80,
                        child: Text(
                          "BUY • SELL • BELONG",
                          style: TextStyle(
                            fontSize: 20,
                            color: theme.primary,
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
                  right: -85,
                  bottom: 35,
                  child: _circle(180, const Color(0xFFD8E7F8)),
                ),
                         
              
              ],
            );
  }
}

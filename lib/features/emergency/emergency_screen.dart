import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'services/emergency_service.dart';

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({
    super.key,
    this.latitude,
    this.longitude,
    this.destinationName,
  });

  final double? latitude;
  final double? longitude;
  final String? destinationName;

  @override
  Widget build(BuildContext context) {
    final lat = latitude;
    final lng = longitude;
    return Scaffold(
      appBar: AppBar(title: const Text('SOS Emergency Assistance')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                icon: const Icon(Icons.call),
                label: const Text('Call 112'),
                onPressed: () async {
                  final opened = await EmergencyService.makePhoneCall('112');
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Open your phone dialer and dial 112.')),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
              const Text('India’s national emergency number'),
              const SizedBox(height: 24),
              if (lat != null && lng != null) ...[
                Text(destinationName ?? 'Saved destination',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('Destination coordinates'),
                SelectableText(EmergencyService.formatCoordinates(lat, lng)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy coordinates'),
                      onPressed: () async {
                        await EmergencyService.copyCoordinates(lat, lng);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Destination coordinates copied')),
                          );
                        }
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.share),
                      label: const Text('Share destination'),
                      onPressed: () => EmergencyService.shareLocation(
                        lat: lat,
                        lng: lng,
                        destinationName: destinationName,
                      ),
                    ),
                  ],
                ),
              ] else
                const Text('Use your phone’s map to find and share your current location.'),
            ],
          ),
        ),
      ),
    );
  }
}

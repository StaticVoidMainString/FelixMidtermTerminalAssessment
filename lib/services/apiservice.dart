import 'dart:convert';
import 'package:http/http.dart' as http;
import 'connectivityservice.dart';

class ApiService {
  Future<String> fetchWeather() async {
    try {
      // Simple direct API call without connectivity check
      final response = await http.get(
        Uri.parse('https://jsonplaceholder.typicode.com/posts/1'),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw 'Request timeout after 15 seconds',
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final title = data['title'] ?? 'No title';
        final body = data['body'] ?? 'No content';
        return 'Sample Post: $title - ${body.length > 50 ? body.substring(0, 50) + '...' : body}';
      } else {
        return 'API responded with status: ${response.statusCode}';
      }
    } catch (e) {
      print('API Error: $e');
      // Return a mock response instead of throwing
      return 'Demo Data: "Mock API Response - This is sample data when network is unavailable"';
    }
  }

  Future<String> fetchRandomQuote() async {
    try {
      final isConnected = await ConnectivityService.isConnected();
      if (!isConnected) {
        throw 'No internet connection available';
      }

      final response = await http.get(
        Uri.parse('https://api.quotable.io/random'),
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw 'Request timeout',
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return '"${data['content']}" - ${data['author']}';
      } else {
        throw 'Quote API unavailable';
      }
    } catch (e) {
      throw 'Failed to fetch quote: ${e.toString()}';
    }
  }

  Future<String> fetchRandomJoke() async {
    try {
      final isConnected = await ConnectivityService.isConnected();
      if (!isConnected) {
        throw 'No internet connection available';
      }

      final response = await http.get(
        Uri.parse('https://official-joke-api.appspot.com/random_joke'),
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw 'Request timeout',
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return '${data['setup']} - ${data['punchline']}';
      } else {
        throw 'Joke API unavailable';
      }
    } catch (e) {
      throw 'Failed to fetch joke: ${e.toString()}';
    }
  }
}
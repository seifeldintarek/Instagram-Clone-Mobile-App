import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:instaclone/screens/profile/others/OthersProfile.dart';
import 'package:instaclone/screens/search/widgets.dart';
import 'package:instaclone/l10n/app_localizations.dart';

class SearchAndExplore extends StatefulWidget {
  const SearchAndExplore({super.key});

  @override
  State<SearchAndExplore> createState() => _SearchAndExploreState();
}

class _SearchAndExploreState extends State<SearchAndExplore> {
  TextEditingController search = TextEditingController();
  Stream<List<Map<String, dynamic>>>? searchStream;

  @override
  void initState() {
    super.initState();
    searchStream = Stream.value([]);
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void onSearchChanged(String value) {
    setState(() {
      searchStream = searchUsersStream(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.sizeOf(context).height,
        screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth * .025,
          vertical: screenHeight * .05,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Box
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: screenHeight * 0.015,
                vertical: screenHeight * .01,
              ),
              child: TextField(
                controller: search,
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: "${AppLocalizations.of(context)!.search}...",
                  prefixIcon: Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.clear),
                    onPressed: () {
                      search.clear();
                      onSearchChanged('');
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey.shade700
                          : Colors.grey.shade300,
                ),
              ),
            ),

            SizedBox(height: screenHeight * 0.02),

            // Search Results
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: searchStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Text(
                        search.text.isEmpty
                            ? 'Start typing to search users...'
                            : 'No users found',
                        style: TextStyle(fontSize: 16),
                      ),
                    );
                  }

                  final results = snapshot.data!;
                  return ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final user = results[i];
                      return Card(
                        margin: EdgeInsets.only(
                          bottom: screenHeight * .01,
                          left: screenWidth * .02,
                          right: screenWidth * .02,
                        ),
                        color:
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.black
                                : Colors.white,
                        elevation: 4,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundImage: NetworkImage(
                              '${user['ProfilePicture']}?v=${DateTime.now().millisecondsSinceEpoch}',
                            ),
                            radius: 20,
                          ),
                          title: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  user['Name'] == "Name"
                                      ? ''
                                      : user['Name'] + ' ',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                              SizedBox(width: screenWidth * .004),
                              Visibility(
                                visible: user['isVerified'],
                                child: Icon(
                                  Icons.verified,
                                  color: Colors.blue,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                          subtitle: AutoSizeText(
                            user['Username'] ?? '',
                            style: TextStyle(
                              color:
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.grey
                                      : Colors.black87,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              Icons.arrow_forward,
                              color: Reused.defaultColor(context),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) =>
                                          Othersprofile(uid: user['uid']),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

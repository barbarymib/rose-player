import 'package:flutter/material.dart';
import 'package:rose_player/core/social/watch_party_service.dart';
import 'package:rose_player/core/social/social_sharing_service.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/presentation/widgets/social/watch_party_widget.dart';
import 'package:rose_player/domain/entities/media_entities.dart';

/// Screen for creating and managing watch parties
class WatchPartyScreen extends StatefulWidget {
  final WatchPartyService watchPartyService;
  final SocialSharingService sharingService;
  final AnalyticsManager analyticsManager;
  final String? contentId;
  final String? contentTitle;
  final String? contentType;

  const WatchPartyScreen({
    Key? key,
    required this.watchPartyService,
    required this.sharingService,
    required this.analyticsManager,
    this.contentId,
    this.contentTitle,
    this.contentType,
  }) : super(key: key);

  @override
  State<WatchPartyScreen> createState() => _WatchPartyScreenState();
}

class _WatchPartyScreenState extends State<WatchPartyScreen> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _partyNameController = TextEditingController();
  final TextEditingController _maxParticipantsController = TextEditingController(text: '10');
  bool _isPrivate = false;
  String? _selectedContentId;
  String? _selectedContentTitle;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    
    // Pre-fill with content info if provided
    _selectedContentId = widget.contentId;
    _selectedContentTitle = widget.contentTitle;
    if (widget.contentTitle != null) {
      _partyNameController.text = 'Watch Party: ${widget.contentTitle}';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _partyNameController.dispose();
    _maxParticipantsController.dispose();
    super.dispose();
  }

  Future<void> _createWatchParty() async {
    final partyName = _partyNameController.text.trim();
    if (partyName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a party name'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final maxParticipants = int.tryParse(_maxParticipantsController.text) ?? 10;

    try {
      await widget.watchPartyService.createWatchParty(
        partyName: partyName,
        contentId: _selectedContentId ?? 'general',
        contentTitle: _selectedContentTitle ?? 'General Viewing',
        contentType: widget.contentType ?? 'general',
        maxParticipants: maxParticipants,
        isPrivate: _isPrivate,
      );

      // Track analytics
      widget.analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyCreated,
        {
          'partyName': partyName,
          'contentId': _selectedContentId,
          'contentTitle': _selectedContentTitle,
          'contentType': widget.contentType,
          'maxParticipants': maxParticipants,
          'isPrivate': _isPrivate,
        },
      );

      // Navigate to active party view
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => _ActiveWatchPartyView(
            watchPartyService: widget.watchPartyService,
            sharingService: widget.sharingService,
            analyticsManager: widget.analyticsManager,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create watch party: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _joinWatchParty() async {
    final partyId = await showDialog<String>(
      context: context,
      builder: (context) => _JoinPartyDialog(),
    );

    if (partyId == null || partyId.isEmpty) return;

    try {
      await widget.watchPartyService.joinWatchParty(partyId: partyId);

      // Track analytics
      widget.analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyJoined,
        {
          'partyId': partyId,
        },
      );

      // Navigate to active party view
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => _ActiveWatchPartyView(
            watchPartyService: widget.watchPartyService,
            sharingService: widget.sharingService,
            analyticsManager: widget.analyticsManager,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to join watch party: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watch Party'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.add_circle_outline), text: 'Create'),
            Tab(icon: Icon(Icons.login), text: 'Join'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Create Party Tab
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Create New Watch Party',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        TextField(
                          controller: _partyNameController,
                          decoration: const InputDecoration(
                            labelText: 'Party Name',
                            hintText: 'Enter a name for your watch party',
                            prefixIcon: Icon(Icons.group),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        TextField(
                          controller: _maxParticipantsController,
                          decoration: const InputDecoration(
                            labelText: 'Max Participants',
                            hintText: 'Maximum number of participants',
                            prefixIcon: Icon(Icons.people),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        
                        const SizedBox(height: 16),
                        
                        SwitchListTile(
                          title: const Text('Private Party'),
                          subtitle: const Text('Only invited users can join'),
                          value: _isPrivate,
                          onChanged: (value) {
                            setState(() {
                              _isPrivate = value;
                            });
                          },
                        ),
                        
                        const SizedBox(height: 24),
                        
                        if (_selectedContentId != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: theme.primaryColor.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.movie,
                                  color: theme.primaryColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Selected Content:',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        _selectedContentTitle ?? 'Unknown',
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 20),
                                  onPressed: () {
                                    setState(() {
                                      _selectedContentId = null;
                                      _selectedContentTitle = null;
                                    });
                                  },
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        
                        ElevatedButton.icon(
                          onPressed: _createWatchParty,
                          icon: const Icon(Icons.add_circle),
                          label: const Text('Create Watch Party'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Quick Actions
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quick Actions',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        
                        ListTile(
                          leading: Icon(Icons.history, color: theme.primaryColor),
                          title: const Text('Recent Parties'),
                          subtitle: const Text('View and rejoin recent watch parties'),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: () {
                            // TODO: Implement recent parties view
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Recent parties feature coming soon!'),
                              ),
                            );
                          },
                        ),
                        
                        ListTile(
                          leading: Icon(Icons.help_outline, color: theme.primaryColor),
                          title: const Text('How It Works'),
                          subtitle: const Text('Learn about watch party features'),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: () {
                            // TODO: Implement help/tutorial
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Help feature coming soon!'),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Join Party Tab
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Join Watch Party',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        Text(
                          'Enter the party ID shared by the host to join their watch party.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        
                        ElevatedButton.icon(
                          onPressed: _joinWatchParty,
                          icon: const Icon(Icons.login),
                          label: const Text('Join Party'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        OutlinedButton.icon(
                          onPressed: () {
                            // TODO: Implement QR code scanning
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('QR code scanning coming soon!'),
                              ),
                            );
                          },
                          icon: const Icon(Icons.qr_code_scanner),
                          label: const Text('Scan QR Code'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Joined Parties History
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Watch Parties',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        
                        StreamBuilder<List<WatchPartyState>>(
                          stream: widget.watchPartyService.partyHistoryStream,
                          builder: (context, snapshot) {
                            final parties = snapshot.data ?? [];
                            
                            if (parties.isEmpty) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    'No watch parties yet',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                              );
                            }
                            
                            return ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: parties.length,
                              itemBuilder: (context, index) {
                                final party = parties[index];
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: theme.primaryColor,
                                    child: Icon(
                                      Icons.group,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  title: Text(party.partyName),
                                  subtitle: Text(
                                    '${party.participants.length} participants',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.grey,
                                    ),
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios),
                                  onTap: () {
                                    // Rejoin party
                                    _rejoinParty(party.partyId);
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _rejoinParty(String partyId) async {
    try {
      await widget.watchPartyService.joinWatchParty(partyId: partyId);
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => _ActiveWatchPartyView(
            watchPartyService: widget.watchPartyService,
            sharingService: widget.sharingService,
            analyticsManager: widget.analyticsManager,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to rejoin party: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

class _JoinPartyDialog extends StatefulWidget {
  @override
  State<_JoinPartyDialog> createState() => _JoinPartyDialogState();
}

class _JoinPartyDialogState extends State<_JoinPartyDialog> {
  final TextEditingController _partyIdController = TextEditingController();

  @override
  void dispose() {
    _partyIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Join Watch Party'),
      content: TextField(
        controller: _partyIdController,
        decoration: const InputDecoration(
          labelText: 'Party ID',
          hintText: 'Enter the party ID from the host',
          prefixIcon: Icon(Icons.group),
          border: OutlineInputBorder(),
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _partyIdController.text.trim()),
          child: const Text('Join'),
        ),
      ],
    );
  }
}

class _ActiveWatchPartyView extends StatefulWidget {
  final WatchPartyService watchPartyService;
  final SocialSharingService sharingService;
  final AnalyticsManager analyticsManager;

  const _ActiveWatchPartyView({
    required this.watchPartyService,
    required this.sharingService,
    required this.analyticsManager,
  });

  @override
  State<_ActiveWatchPartyView> createState() => _ActiveWatchPartyViewState();
}

class _ActiveWatchPartyViewState extends State<_ActiveWatchPartyView> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<WatchPartyState>(
          stream: widget.watchPartyService.partyStateStream,
          builder: (context, snapshot) {
            final partyState = snapshot.data;
            return Text(partyState?.partyName ?? 'Watch Party');
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              final partyId = widget.watchPartyService.currentPartyId;
              if (partyId != null) {
                widget.sharingService.shareWatchParty(
                  partyId: partyId,
                  partyName: widget.watchPartyService.currentState?.partyName ?? 'Watch Party',
                  contentTitle: widget.watchPartyService.currentState?.contentTitle ?? 'Content',
                  maxParticipants: widget.watchPartyService.currentState?.maxParticipants ?? 10,
                  context: context,
                );
              }
            },
            tooltip: 'Invite Friends',
          ),
        ],
      ),
      body: Column(
        children: [
          // Party Info Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.primaryColor.withOpacity(0.1),
              border: Border(
                bottom: BorderSide(color: theme.dividerColor),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: theme.primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Party Information',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                StreamBuilder<WatchPartyState>(
                  stream: widget.watchPartyService.partyStateStream,
                  builder: (context, snapshot) {
                    final partyState = snapshot.data;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Content: ${partyState?.contentTitle ?? "Not specified"}',
                          style: theme.textTheme.bodyMedium,
                        ),
                        Text(
                          'Host: ${partyState?.hostUserName ?? "Unknown"}',
                          style: theme.textTheme.bodyMedium,
                        ),
                        Text(
                          'Participants: ${widget.watchPartyService.participants.length}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          
          // Main Watch Party Widget
          Expanded(
            child: WatchPartyWidget(
              watchPartyService: widget.watchPartyService,
              sharingService: widget.sharingService,
              analyticsManager: widget.analyticsManager,
              contentId: widget.watchPartyService.currentState?.contentId ?? '',
              contentTitle: widget.watchPartyService.currentState?.contentTitle ?? '',
              contentType: widget.watchPartyService.currentState?.contentType ?? '',
              onPartyEnded: () {
                Navigator.pop(context);
              },
              showChat: true,
              showParticipants: true,
              isCompact: false,
            ),
          ),
        ],
      ),
    );
  }
}
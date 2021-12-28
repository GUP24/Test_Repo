IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOOrgField]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOOrgField]
	

CREATE TABLE [dbo].[DataIOOrgField](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('OF'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[OrgFieldName]					varchar(255) NULL,
	[OrgFieldValue]					varchar(255) NULL,
	[OrgFieldDate]					smalldatetime NULL,
	CONSTRAINT [PK_DataIOOrgField] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOOrgField ON DataIOOrgField (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOOrgField]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOOrgField]
	

CREATE TABLE [dbo].[ArchiveDataIOOrgField](
	[mapRecordID]					bigint NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID]			int NOT NULL,
	[mapArchiveEndLogID]			int NOT NULL,
	[mapArchiveDeleteLogID]			int NULL,
	[mapArchiveIsCurrent]			bit NOT NULL,
	[mapArchiveIsDeleted]			bit NOT NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[OrgFieldName]					varchar(255) NULL,
	[OrgFieldValue]					varchar(255) NULL,
	[OrgFieldDate]					smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOOrgField ON ArchiveDataIOOrgField (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOOrgFieldHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOOrgFieldHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOOrgFieldHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID]			int NOT NULL,
	[mapArchiveEndLogID]			int NOT NULL,
	[mapArchiveDeleteLogID]			int NULL,
	[mapArchiveIsCurrent]			bit NOT NULL,
	[mapArchiveIsDeleted]			bit NOT NULL,
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[OrgFieldName]					varchar(255) NULL,
	[OrgFieldValue]					varchar(255) NULL,
	[OrgFieldDate]					smalldatetime NULL,
	CONSTRAINT [PK_ArchiveDataIOOrgFieldHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOOrgFieldHistory ON ArchiveDataIOOrgFieldHistory (mapJobID, mapDirectionFlag, mapClientID)
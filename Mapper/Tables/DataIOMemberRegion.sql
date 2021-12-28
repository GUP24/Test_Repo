IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOMemberRegion]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOMemberRegion]
	

CREATE TABLE [dbo].[DataIOMemberRegion](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[MemberID]						varchar(50) NOT NULL,
	
	[MemberRegionID] 				varchar(50) NULL,
	[RegionID] 						varchar(50) NULL,
	[EffectiveDate] 				smalldatetime NULL,
	[TerminationDate] 				smalldatetime NULL,
	 CONSTRAINT [PK_DataIOMemberRegion] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)


CREATE CLUSTERED INDEX IX_DataIOMemberRegion ON DataIOMemberRegion (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_DataIOMemberRegion_MemberID ON DataIOMemberRegion (mapJobID, mapDirectionFlag) INCLUDE (MemberID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberRegion]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberRegion]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberRegion](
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
	[MemberID]						varchar(50) NOT NULL,
	
	[MemberRegionID] 				varchar(50) NULL,
	[RegionID] 						varchar(50) NULL,
	[EffectiveDate] 				smalldatetime NULL,
	[TerminationDate] 				smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberRegion ON ArchiveDataIOMemberRegion (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOMemberRegion_MemberID ON ArchiveDataIOMemberRegion (mapJobID, mapDirectionFlag) INCLUDE (MemberID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberRegionHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberRegionHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberRegionHistory](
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
	[MemberID]						varchar(50) NOT NULL,
	
	[MemberRegionID] 				varchar(50) NULL,
	[RegionID] 						varchar(50) NULL,
	[EffectiveDate] 				smalldatetime NULL,
	[TerminationDate] 				smalldatetime NULL,
	 CONSTRAINT [PK_ArchiveDataIOMemberRegion] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberRegionHistory ON ArchiveDataIOMemberRegionHistory (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOMemberRegionHistory_MemberID ON ArchiveDataIOMemberRegionHistory (mapJobID, mapDirectionFlag) INCLUDE (MemberID)
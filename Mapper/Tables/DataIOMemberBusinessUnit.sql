IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOMemberBusinessUnit]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOMemberBusinessUnit]
	

CREATE TABLE [dbo].[DataIOMemberBusinessUnit](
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
	
	[MemberBusinessUnitID]			varchar(50) NULL,
	[BusinessUnitID]				varchar(50) NULL,
	[EffectiveDate]					smalldatetime NULL,
	[TerminationDate]				smalldatetime NULL,
	 CONSTRAINT [PK_DataIOMemberBusinessUnit] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)


CREATE CLUSTERED INDEX IX_DataIOMemberBusinessUnit ON DataIOMemberBusinessUnit (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_DataIOMemberBusinessUnit_MemberID ON DataIOMemberBusinessUnit (mapJobID, mapDirectionFlag) INCLUDE (MemberID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberBusinessUnit]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberBusinessUnit]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberBusinessUnit](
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
	
	[MemberBusinessUnitID]			varchar(50) NULL,
	[BusinessUnitID]				varchar(50) NULL,
	[EffectiveDate]					smalldatetime NULL,
	[TerminationDate]				smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberBusinessUnit ON ArchiveDataIOMemberBusinessUnit (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOMemberBusinessUnit_MemberID ON ArchiveDataIOMemberBusinessUnit (mapJobID, mapDirectionFlag) INCLUDE (MemberID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberBusinessUnitHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberBusinessUnitHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberBusinessUnitHistory](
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
	
	[MemberBusinessUnitID]			varchar(50) NULL,
	[BusinessUnitID]				varchar(50) NULL,
	[EffectiveDate]					smalldatetime NULL,
	[TerminationDate]				smalldatetime NULL,
	 CONSTRAINT [PK_ArchiveDataIOMemberBusinessUnit] PRIMARY KEY NONCLUSTERED
(
	[mapRecordID] ASC
) ON [PRIMARY] 
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberBusinessUnitHistory ON ArchiveDataIOMemberBusinessUnitHistory (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOMemberBusinessUnitHistory_MemberID ON ArchiveDataIOMemberBusinessUnitHistory (mapJobID, mapDirectionFlag) INCLUDE (MemberID)
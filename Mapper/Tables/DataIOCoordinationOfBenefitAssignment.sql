IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOCoordinationOfBenefitAssignment]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOCoordinationOfBenefitAssignment]
	

CREATE TABLE [dbo].[DataIOCoordinationOfBenefitAssignment](
	[mapRecordID] [bigint]			IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('CA'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[COB_ID]						int NULL,
	[CoverageBeginDate]				smalldatetime NULL,
	[CoverageEndDate]				smalldatetime NULL,
	CONSTRAINT [PK_DataIOCoordinationOfBenefitAssignment] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOCoordinationOfBenefitAssignment ON DataIOCoordinationOfBenefitAssignment (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOCoordinationOfBenefitAssignment]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOCoordinationOfBenefitAssignment]
	

CREATE TABLE [dbo].[ArchiveDataIOCoordinationOfBenefitAssignment](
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

	[COB_ID]						int NULL,
	[CoverageBeginDate]				smalldatetime NULL,
	[CoverageEndDate]				smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOCoordinationOfBenefitAssignment ON ArchiveDataIOCoordinationOfBenefitAssignment (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOCoordinationOfBenefitAssignmentHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOCoordinationOfBenefitAssignmentHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOCoordinationOfBenefitAssignmentHistory](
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

	[COB_ID]						int NULL,
	[CoverageBeginDate]				smalldatetime NULL,
	[CoverageEndDate]				smalldatetime NULL,
	CONSTRAINT [PK_ArchiveDataIOCoordinationOfBenefitAssignmentHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOCoordinationOfBenefitAssignmentHistory ON ArchiveDataIOCoordinationOfBenefitAssignmentHistory (mapJobID, mapDirectionFlag, mapClientID)
IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOPremiumPayment]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOPremiumPayment]
	

CREATE TABLE [dbo].[DataIOPremiumPayment](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('PP'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[ClientLocation]				varchar(50) NULL,
	[ProductCode]					int NULL,
	[PaymentTypeID]					int NULL,
	[PaymentAmount]					decimal NULL,
	[PaymentDate]					smalldatetime NULL,
	CONSTRAINT [PK_DataIOPremiumPayment] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOPremiumPayment ON DataIOPremiumPayment (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOPremiumPayment]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOPremiumPayment]
	

CREATE TABLE [dbo].[ArchiveDataIOPremiumPayment](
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

	[ClientLocation]				varchar(50) NULL,
	[ProductCode]					int NULL,
	[PaymentTypeID]					int NULL,
	[PaymentAmount]					decimal NULL,
	[PaymentDate]					smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOPremiumPayment ON ArchiveDataIOPremiumPayment (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOPremiumPaymentHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOPremiumPaymentHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOPremiumPaymentHistory](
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

	[ClientLocation]				varchar(50) NULL,
	[ProductCode]					int NULL,
	[PaymentTypeID]					int NULL,
	[PaymentAmount]					decimal NULL,
	[PaymentDate]					smalldatetime NULL,
	CONSTRAINT [PK_ArchiveDataIOPremiumPaymentHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOPremiumPaymentHistory ON ArchiveDataIOPremiumPaymentHistory (mapJobID, mapDirectionFlag, mapClientID)
IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOSalaryIllustration]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOSalaryIllustration]
	

CREATE TABLE [dbo].[DataIOSalaryIllustration](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('SI'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[WithholdingStateCode]			varchar(50) NULL,
	[StateMaritalStatusID]			int NULL,
	[GrossAnnualPay]				decimal NULL,
	[LocalTaxPercent]				decimal NULL,
	[LocalTaxDollarAmount]			decimal NULL,
	[FederalExemptions]				int NULL,
	[StateExemptions]				int NULL,
	[OtherDeductions]				decimal NULL,
	[BenefitBankAmount]				decimal NULL,
	[FICAMedicareFlag]				int NULL,
	[FederalMaritalStatusID]		int NULL,
	[GrossPayPerPayPeriod]			decimal NULL,
	[StateExceptions]				decimal NULL,
	[StateExceptions1]				decimal NULL,
	[StateExceptions2]				decimal NULL,
	[StateExceptions3]				decimal NULL,
	CONSTRAINT [PK_DataIOSalaryIllustration] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOSalaryIllustration ON DataIOSalaryIllustration (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOSalaryIllustration]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOSalaryIllustration]
	

CREATE TABLE [dbo].[ArchiveDataIOSalaryIllustration](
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

	[WithholdingStateCode]			varchar(50) NULL,
	[StateMaritalStatusID]			int NULL,
	[GrossAnnualPay]				decimal NULL,
	[LocalTaxPercent]				decimal NULL,
	[LocalTaxDollarAmount]			decimal NULL,
	[FederalExemptions]				int NULL,
	[StateExemptions]				int NULL,
	[OtherDeductions]				decimal NULL,
	[BenefitBankAmount]				decimal NULL,
	[FICAMedicareFlag]				int NULL,
	[FederalMaritalStatusID]		int NULL,
	[GrossPayPerPayPeriod]			decimal NULL,
	[StateExceptions]				decimal NULL,
	[StateExceptions1]				decimal NULL,
	[StateExceptions2]				decimal NULL,
	[StateExceptions3]				decimal NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOSalaryIllustration ON ArchiveDataIOSalaryIllustration (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOSalaryIllustrationHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOSalaryIllustrationHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOSalaryIllustrationHistory](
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

	[WithholdingStateCode]			varchar(50) NULL,
	[StateMaritalStatusID]			int NULL,
	[GrossAnnualPay]				decimal NULL,
	[LocalTaxPercent]				decimal NULL,
	[LocalTaxDollarAmount]			decimal NULL,
	[FederalExemptions]				int NULL,
	[StateExemptions]				int NULL,
	[OtherDeductions]				decimal NULL,
	[BenefitBankAmount]				decimal NULL,
	[FICAMedicareFlag]				int NULL,
	[FederalMaritalStatusID]		int NULL,
	[GrossPayPerPayPeriod]			decimal NULL,
	[StateExceptions]				decimal NULL,
	[StateExceptions1]				decimal NULL,
	[StateExceptions2]				decimal NULL,
	[StateExceptions3]				decimal NULL,
	CONSTRAINT [PK_ArchiveDataIOSalaryIllustrationHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOSalaryIllustrationHistory ON ArchiveDataIOSalaryIllustrationHistory (mapJobID, mapDirectionFlag, mapClientID)

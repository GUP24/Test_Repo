IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOCoordinationOfBenefit]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOCoordinationOfBenefit]
	

CREATE TABLE [dbo].[DataIOCoordinationOfBenefit](
	[mapRecordID] [bigint]			IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('CB'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,

	[COB_ID]						int NULL,
	[PHSSN]							varchar(11) NULL,
	[PHLastName]					varchar(50) NULL,
	[PHFirstName]					varchar(50) NULL,
	[PHMiddleName]					varchar(50) NULL,
	[OICompanyName]					varchar(50) NULL,
	[OIInsuranceTypeID]				int NULL,
	[OIPlanName]					varchar(50) NULL,
	[OIPolicyNumber]				varchar(50) NULL,
	[OIRefQualifierID]				varchar(50) NULL,
	[OICoverageLevel]				varchar(50) NULL,
	[OIEffectiveDate]				smalldatetime NULL,
	[OITerminationDate]				smalldatetime NULL,
	[OtherEmpProdInsurance]			varchar(50) NULL,
	[ResponsiblePayerSequenceID]	varchar(50) NULL,
	CONSTRAINT [PK_DataIOCoordinationOfBenefit] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOCoordinationOfBenefit ON DataIOCoordinationOfBenefit (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOCoordinationOfBenefit]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOCoordinationOfBenefit]
	

CREATE TABLE [dbo].[ArchiveDataIOCoordinationOfBenefit](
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
	[PHSSN]							varchar(11) NULL,
	[PHLastName]					varchar(50) NULL,
	[PHFirstName]					varchar(50) NULL,
	[PHMiddleName]					varchar(50) NULL,
	[OICompanyName]					varchar(50) NULL,
	[OIInsuranceTypeID]				int NULL,
	[OIPlanName]					varchar(50) NULL,
	[OIPolicyNumber]				varchar(50) NULL,
	[OIRefQualifierID]				varchar(50) NULL,
	[OICoverageLevel]				varchar(50) NULL,
	[OIEffectiveDate]				smalldatetime NULL,
	[OITerminationDate]				smalldatetime NULL,
	[OtherEmpProdInsurance]			varchar(50) NULL,
	[ResponsiblePayerSequenceID]	varchar(50) NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOCoordinationOfBenefit ON ArchiveDataIOCoordinationOfBenefit (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOCoordinationOfBenefitHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOCoordinationOfBenefitHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOCoordinationOfBenefitHistory](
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
	[PHSSN]							varchar(11) NULL,
	[PHLastName]					varchar(50) NULL,
	[PHFirstName]					varchar(50) NULL,
	[PHMiddleName]					varchar(50) NULL,
	[OICompanyName]					varchar(50) NULL,
	[OIInsuranceTypeID]				int NULL,
	[OIPlanName]					varchar(50) NULL,
	[OIPolicyNumber]				varchar(50) NULL,
	[OIRefQualifierID]				varchar(50) NULL,
	[OICoverageLevel]				varchar(50) NULL,
	[OIEffectiveDate]				smalldatetime NULL,
	[OITerminationDate]				smalldatetime NULL,
	[OtherEmpProdInsurance]			varchar(50) NULL,
	[ResponsiblePayerSequenceID]	varchar(50) NULL,
	CONSTRAINT [PK_ArchiveDataIOCoordinationOfBenefitHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOCoordinationOfBenefitHistory ON ArchiveDataIOCoordinationOfBenefitHistory (mapJobID, mapDirectionFlag, mapClientID)
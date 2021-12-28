IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOMemberAdditionalInfo]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOMemberAdditionalInfo]
	

CREATE TABLE [dbo].[DataIOMemberAdditionalInfo](
	[mapRecordID]						bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]					[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]							int NOT NULL,
	[mapJobRunLogID]					int NOT NULL,
	[mapDirectionFlag]					int NOT NULL DEFAULT (1),
	[mapSystemID]						int NOT NULL,
	[mapClientID]						int NOT NULL,
	[mapRecordType]						varchar(10) NULL DEFAULT ('MA'),
	[mapActionCode]						varchar(10) NULL,
	[mapErrorCode]						int NULL,	
	[ClientGroupID]						varchar(50) NULL,
	[ClientKey] 						varchar(50) NULL,
	[SubscriberID]						varchar(50) NOT NULL,
	[MemberID]							varchar(50) NOT NULL,
	
	[SeniorityDate]						smalldatetime NULL,
	[TerminationReason]					varchar(50) NULL,
	[TerminationCode]					varchar(50) NULL,
	[LastDayWorked]						smalldatetime NULL,
	[RegionCode]						varchar(50) NULL,
	[RegionChangeDate]					smalldatetime NULL,
	[PersonalDays]						decimal NULL,
	[Holidays]							decimal NULL,
	[Vacation]							decimal NULL,
	[PaidTimeOff]						decimal NULL,
	[SickTime]							decimal NULL,
	[BusinessUnitCode]					varchar(50) NULL,
	[BusinessUnitChangeDate]			smalldatetime NULL,
	[FullTimeStudentFlag]				int NULL,
	[FullTimeStudentVerificationDate]	smalldatetime NULL,
	[EthnicCode]						varchar(50) NULL,
	[CitizenshipStatus]					varchar(50) NULL,
	[HealthRelatedCode]					varchar(50) NULL,
	[TobaccoUserFlag]					int NULL,
	[Height]							decimal NULL,
	[Weight]							decimal NULL,
	[MailingAddress1]					varchar(50) NULL,
	[MailingAddress2]					varchar(50) NULL,
	[MailingCity]						varchar(50) NULL,
	[MailingState]						varchar(50) NULL,
	[MailingZip]						varchar(10) NULL,
	[MailingCounty]						varchar(50) NULL,
	[MailingCountry]					varchar(50) NULL,
	[HomePhone2]						varchar(20) NULL,
	[CellPhone2]						varchar(20) NULL,
	[WorkPhone2]						varchar(20) NULL,
	[WorkPhone2Ext]						varchar(10) NULL,
	[Fax2]								varchar(20) NULL,
	[Email2]							varchar(50) NULL,	
	[SchoolName]						varchar(50) NULL,
	[SchoolAddress1]					varchar(50) NULL,
	[SchoolAddress2]					varchar(50) NULL,
	[SchoolCity]						varchar(50) NULL,
	[SchoolState]						varchar(50) NULL,
	[SchoolZip]							varchar(10) NULL,
	[SchoolPhone]						varchar(20) NULL,
	[CustodialFlag]						int NULL,
	[ResponsiblePersonCode]				varchar(50) NULL,
	[CustodialFirstName]				varchar(50) NULL,
	[CustodialLastName]					varchar(50) NULL,
	[CustodialAddress1]					varchar(50) NULL,
	[CustodialAddress2]					varchar(50) NULL,
	[CustodialCity]						varchar(50) NULL,
	[CustodialState]					varchar(50) NULL,
	[CustodialZip]						varchar(10) NULL,
	[CustodialPhone]					varchar(20) NULL,	
	[AutoEnrollFlag]					int NULL,
	[ImportTypeCode]					varchar(100) NULL,
	[ImportOptionCode]					varchar(10) NULL,
	 CONSTRAINT [PK_DataIOMemberAdditionalInfo] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

-- CREATE CLUSTERED INDEX IX_DataIOMemberAdditionalInfo ON DataIOMemberAdditionalInfo (mapJobID, mapDirectionFlag, mapClientID)
CREATE CLUSTERED INDEX IX_DataIOMemberAdditionalInfo ON DataIOMemberAdditionalInfo (MemberID, SubscriberID, mapJobID)		--, mapDirectionFlag
-- DROP INDEX IX_DataIOMemberAdditionalInfo ON DataIOMemberAdditionalInfo

CREATE NONCLUSTERED INDEX IX_DataIOMemberAdditionalInfo_MemberID ON DataIOMemberAdditionalInfo (mapJobID, mapDirectionFlag) INCLUDE (MemberID)
-- DROP INDEX IX_DataIOMemberAdditionalInfo_MemberID ON DataIOMemberAdditionalInfo

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberAdditionalInfo]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberAdditionalInfo]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberAdditionalInfo](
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
	[ClientGroupID]						varchar(50) NULL,
	[ClientKey] 						varchar(50) NULL,
	[SubscriberID]						varchar(50) NOT NULL,
	[MemberID]							varchar(50) NOT NULL,
	
	[SeniorityDate]						smalldatetime NULL,
	[TerminationReason]					varchar(50) NULL,
	[TerminationCode]					varchar(50) NULL,
	[LastDayWorked]						smalldatetime NULL,
	[RegionCode]						varchar(50) NULL,
	[RegionChangeDate]					smalldatetime NULL,
	[PersonalDays]						decimal NULL,
	[Holidays]							decimal NULL,
	[Vacation]							decimal NULL,
	[PaidTimeOff]						decimal NULL,
	[SickTime]							decimal NULL,
	[BusinessUnitCode]					varchar(50) NULL,
	[BusinessUnitChangeDate]			smalldatetime NULL,
	[FullTimeStudentFlag]				int NULL,
	[FullTimeStudentVerificationDate]	smalldatetime NULL,
	[EthnicCode]						varchar(50) NULL,
	[CitizenshipStatus]					varchar(50) NULL,
	[HealthRelatedCode]					varchar(50) NULL,
	[TobaccoUserFlag]					int NULL,
	[Height]							decimal NULL,
	[Weight]							decimal NULL,
	[MailingAddress1]					varchar(50) NULL,
	[MailingAddress2]					varchar(50) NULL,
	[MailingCity]						varchar(50) NULL,
	[MailingState]						varchar(50) NULL,
	[MailingZip]						varchar(10) NULL,
	[MailingCounty]						varchar(50) NULL,
	[MailingCountry]					varchar(50) NULL,
	[HomePhone2]						varchar(20) NULL,
	[CellPhone2]						varchar(20) NULL,
	[WorkPhone2]						varchar(20) NULL,
	[WorkPhone2Ext]						varchar(10) NULL,
	[Fax2]								varchar(20) NULL,
	[Email2]							varchar(50) NULL,	
	[SchoolName]						varchar(50) NULL,
	[SchoolAddress1]					varchar(50) NULL,
	[SchoolAddress2]					varchar(50) NULL,
	[SchoolCity]						varchar(50) NULL,
	[SchoolState]						varchar(50) NULL,
	[SchoolZip]							varchar(10) NULL,
	[SchoolPhone]						varchar(20) NULL,
	[CustodialFlag]						int NULL,
	[ResponsiblePersonCode]				varchar(50) NULL,
	[CustodialFirstName]				varchar(50) NULL,
	[CustodialLastName]					varchar(50) NULL,
	[CustodialAddress1]					varchar(50) NULL,
	[CustodialAddress2]					varchar(50) NULL,
	[CustodialCity]						varchar(50) NULL,
	[CustodialState]					varchar(50) NULL,
	[CustodialZip]						varchar(10) NULL,
	[CustodialPhone]					varchar(20) NULL,	
	[AutoEnrollFlag]					int NULL,
	[ImportTypeCode]					varchar(100) NULL,
	[ImportOptionCode]					varchar(10) NULL
)

-- CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberAdditionalInfo ON ArchiveDataIOMemberAdditionalInfo (mapJobID, mapDirectionFlag, mapClientID)
CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberAdditionalInfo ON ArchiveDataIOMemberAdditionalInfo (MemberID, SubscriberID, mapJobID)		--, mapDirectionFlag
-- DROP INDEX IX_ArchiveDataIOMemberAdditionalInfo ON ArchiveDataIOMemberAdditionalInfo

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOMemberAdditionalInfo_MemberID ON ArchiveDataIOMemberAdditionalInfo (mapJobID, mapDirectionFlag) INCLUDE (MemberID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberAdditionalInfoHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberAdditionalInfoHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberAdditionalInfoHistory](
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
	[ClientGroupID]						varchar(50) NULL,
	[ClientKey] 						varchar(50) NULL,
	[SubscriberID]						varchar(50) NOT NULL,
	[MemberID]							varchar(50) NOT NULL,
	
	[SeniorityDate]						smalldatetime NULL,
	[TerminationReason]					varchar(50) NULL,
	[TerminationCode]					varchar(50) NULL,
	[LastDayWorked]						smalldatetime NULL,
	[RegionCode]						varchar(50) NULL,
	[RegionChangeDate]					smalldatetime NULL,
	[PersonalDays]						decimal NULL,
	[Holidays]							decimal NULL,
	[Vacation]							decimal NULL,
	[PaidTimeOff]						decimal NULL,
	[SickTime]							decimal NULL,
	[BusinessUnitCode]					varchar(50) NULL,
	[BusinessUnitChangeDate]			smalldatetime NULL,
	[FullTimeStudentFlag]				int NULL,
	[FullTimeStudentVerificationDate]	smalldatetime NULL,
	[EthnicCode]						varchar(50) NULL,
	[CitizenshipStatus]					varchar(50) NULL,
	[HealthRelatedCode]					varchar(50) NULL,
	[TobaccoUserFlag]					int NULL,
	[Height]							decimal NULL,
	[Weight]							decimal NULL,
	[MailingAddress1]					varchar(50) NULL,
	[MailingAddress2]					varchar(50) NULL,
	[MailingCity]						varchar(50) NULL,
	[MailingState]						varchar(50) NULL,
	[MailingZip]						varchar(10) NULL,
	[MailingCounty]						varchar(50) NULL,
	[MailingCountry]					varchar(50) NULL,
	[HomePhone2]						varchar(20) NULL,
	[CellPhone2]						varchar(20) NULL,
	[WorkPhone2]						varchar(20) NULL,
	[WorkPhone2Ext]						varchar(10) NULL,
	[Fax2]								varchar(20) NULL,
	[Email2]							varchar(50) NULL,	
	[SchoolName]						varchar(50) NULL,
	[SchoolAddress1]					varchar(50) NULL,
	[SchoolAddress2]					varchar(50) NULL,
	[SchoolCity]						varchar(50) NULL,
	[SchoolState]						varchar(50) NULL,
	[SchoolZip]							varchar(10) NULL,
	[SchoolPhone]						varchar(20) NULL,
	[CustodialFlag]						int NULL,
	[ResponsiblePersonCode]				varchar(50) NULL,
	[CustodialFirstName]				varchar(50) NULL,
	[CustodialLastName]					varchar(50) NULL,
	[CustodialAddress1]					varchar(50) NULL,
	[CustodialAddress2]					varchar(50) NULL,
	[CustodialCity]						varchar(50) NULL,
	[CustodialState]					varchar(50) NULL,
	[CustodialZip]						varchar(10) NULL,
	[CustodialPhone]					varchar(20) NULL,	
	[AutoEnrollFlag]					int NULL,
	[ImportTypeCode]					varchar(100) NULL,
	[ImportOptionCode]					varchar(10) NULL,
	 CONSTRAINT [PK_ArchiveDataIOMemberAdditionalInfoHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

-- CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberAdditionalInfoHistory ON ArchiveDataIOMemberAdditionalInfoHistory (mapJobID, mapDirectionFlag, mapClientID)
CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberAdditionalInfoHistory ON ArchiveDataIOMemberAdditionalInfoHistory (MemberID, SubscriberID, mapJobID)		--, mapDirectionFlag
-- DROP INDEX IX_ArchiveDataIOMemberAdditionalInfoHistory ON ArchiveDataIOMemberAdditionalInfoHistory

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOMemberAdditionalInfoHistory_MemberID ON ArchiveDataIOMemberAdditionalInfoHistory (mapJobID, mapDirectionFlag) INCLUDE (MemberID)
IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOMember]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOMember]
	

CREATE TABLE [dbo].[DataIOMember](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('ME'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,
	[MemberGUID]					varchar(50) NULL,
	[TestFlag]						int NULL DEFAULT (0),
	[RelationCode]					varchar(50) NULL DEFAULT ('E'),
	[SSN]							varchar(11) NULL,	
	[DependentOrder]				int NULL,
	[BeneficiaryCode]				varchar(50) NULL,
	[VerificationFlag]				int NULL,
	[VerificationEffectiveDate]		smalldatetime NULL,	
	[EmploymentStatusCode]			varchar(50) NULL,
	[EmploymentStatusEffectiveDate]	smalldatetime NULL,
	[MemberStatusCode]				varchar(50) NULL,
	[MemberStatusEffectiveDate]		smalldatetime NULL,
	[ClassCode]						varchar(50) NULL,
	[ClassEffectiveDate]			smalldatetime NULL,
	[LocationCode]					varchar(50) NULL,
	[LocationEffectiveDate]			smalldatetime NULL,
	[DepartmentCode]				varchar(50) NULL,
	[DepartmentEffectiveDate]		smalldatetime NULL,
	[JobTitleCode]					varchar(150) NULL,
	[JobTitleEffectiveDate]			smalldatetime NULL,
	[OccupationCode]				varchar(50) NULL,
	[HoursWorkedPerWeek]			decimal NULL,
	[PayCycleCode]					varchar(50) NULL,
	[PayStatusCode]					varchar(50) NULL,
	[PayCheckFreq]					int NULL,
	[BirthDate]						smalldatetime NULL,
	[BirthState]					varchar(50) NULL,
	[HireDate] 						smalldatetime NULL,
	[RehireDate]					smalldatetime NULL,
	[AdjustedHireDate]				smalldatetime NULL,
	[TerminationDate] 				smalldatetime NULL,
	[RetirementDate] 				smalldatetime NULL,
	[LOABeginDate]					smalldatetime NULL,
	[LOAEndDate]					smalldatetime NULL,
	[LOAStatusCode]					varchar(50) NULL,
	[LOAPayStatusCode]				varchar(50) NULL,
	[LTDBeginDate]					smalldatetime NULL,
	[LTDEndDate]					smalldatetime NULL,
	[DeathDate] 					smalldatetime NULL,
	[DisabledFlag]					int NULL,
	[LoginUserName]					varchar(50) NULL,
	[LoginPassword]					varchar(50) NULL,
	[GenderCode]					varchar(50) NULL,
	[MaritalStatusCode]				varchar(50) NULL,
	[NamePrefix]					varchar(10) NULL,
	[NameFirst]						varchar(50) NULL,
	[NameMiddle]					varchar(50) NULL,
	[NameLast]						varchar(50) NULL,
	[NameSuffix]					varchar(10) NULL,
	[Address1]						varchar(50) NULL,
	[Address2] 						varchar(50) NULL,
	[City]  						varchar(50) NULL,
	[State]  						varchar(50) NULL,
	[Zip]							varchar(10) NULL,
	[County]						varchar(50) NULL,
	[Country]						varchar(50) NULL,
	[AddressEffectiveDate]			smalldatetime NULL,	
	[OverrideEligibilityFlag]		int NULL,
	[OverrideZip]					varchar(10) NULL,
	[OverrideState]					varchar(50) NULL,
	[HomePhone] 					varchar(20) NULL,
	[CellPhone] 					varchar(20) NULL,
	[WorkPhone] 					varchar(20) NULL,
	[WorkPhoneExt] 					varchar(10) NULL,
	[Fax]							varchar(20) NULL,
	[Email]							varchar(50) NULL, 
	[LocationCode2]					varchar(50) NULL, 
	[DivisionCode]					varchar(50) NULL, 
	[DivisionEffectiveDate]			smalldatetime NULL,	
	 CONSTRAINT [PK_DataIOMember] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)


CREATE CLUSTERED INDEX IX_DataIOMember ON DataIOMember (MemberID, SubscriberID, RelationCode, mapJobID)		--, mapDirectionFlag
-- DROP INDEX IX_DataIOMember ON DataIOMember

CREATE NONCLUSTERED INDEX IX_DataIOMember_MemberID ON DataIOMember (mapJobID, mapDirectionFlag, RelationCode) INCLUDE (MemberID)
--CREATE NONCLUSTERED INDEX IX_DataIOMember_mapJobID ON DataIOMember (mapJobID)
--CREATE NONCLUSTERED INDEX IX_DataIOMember_mapDirectionFlag ON DataIOMember (mapDirectionFlag)
--CREATE NONCLUSTERED INDEX IX_DataIOMember_mapClientID ON DataIOMember (mapClientID)
--CREATE NONCLUSTERED INDEX IX_DataIOMember_SubscriberID ON DataIOMember (SubscriberID)
--CREATE NONCLUSTERED INDEX IX_DataIOMember_RelationCode ON DataIOMember (RelationCode)

--DROP INDEX IX_DataIOMember_mapJobID ON DataIOMember
--DROP INDEX IX_DataIOMember_mapDirectionFlag ON DataIOMember
--DROP INDEX IX_DataIOMember_mapClientID ON DataIOMember
--DROP INDEX IX_DataIOMember_SubscriberID ON DataIOMember
--DROP INDEX IX_DataIOMember_MemberID ON DataIOMember
--DROP INDEX IX_DataIOMember_RelationCode ON DataIOMember


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMember]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMember]
	

CREATE TABLE [dbo].[ArchiveDataIOMember](
	[mapRecordID]					bigint NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL,
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('ME'),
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
	
	[MemberGUID]					varchar(50) NULL,
	[TestFlag]						int NULL,
	[RelationCode]					varchar(50) NULL,
	[SSN]							varchar(11) NULL,	
	[DependentOrder]				int NULL,
	[BeneficiaryCode]				varchar(50) NULL,
	[VerificationFlag]				int NULL,
	[VerificationEffectiveDate]		smalldatetime NULL,	
	[EmploymentStatusCode]			varchar(50) NULL,
	[EmploymentStatusEffectiveDate]	smalldatetime NULL,
	[MemberStatusCode]				varchar(50) NULL,
	[MemberStatusEffectiveDate]		smalldatetime NULL,
	[ClassCode]						varchar(50) NULL,
	[ClassEffectiveDate]			smalldatetime NULL,
	[LocationCode]					varchar(50) NULL,
	[LocationEffectiveDate]			smalldatetime NULL,
	[DepartmentCode]				varchar(50) NULL,
	[DepartmentEffectiveDate]		smalldatetime NULL,
	[JobTitleCode]					varchar(150) NULL,
	[JobTitleEffectiveDate]			smalldatetime NULL,
	[OccupationCode]				varchar(50) NULL,
	[HoursWorkedPerWeek]			decimal NULL,
	[PayCycleCode]					varchar(50) NULL,
	[PayStatusCode]					varchar(50) NULL,
	[PayCheckFreq]					int NULL,
	[BirthDate]						smalldatetime NULL,
	[BirthState]					varchar(50) NULL,
	[HireDate] 						smalldatetime NULL,
	[RehireDate]					smalldatetime NULL,
	[AdjustedHireDate]				smalldatetime NULL,
	[TerminationDate] 				smalldatetime NULL,
	[RetirementDate] 				smalldatetime NULL,
	[LOABeginDate]					smalldatetime NULL,
	[LOAEndDate]					smalldatetime NULL,
	[LOAStatusCode]					varchar(50) NULL,
	[LOAPayStatusCode]				varchar(50) NULL,
	[LTDBeginDate]					smalldatetime NULL,
	[LTDEndDate]					smalldatetime NULL,
	[DeathDate] 					smalldatetime NULL,
	[DisabledFlag]					int NULL,
	[LoginUserName]					varchar(50) NULL,
	[LoginPassword]					varchar(50) NULL,
	[GenderCode]					varchar(50) NULL,
	[MaritalStatusCode]				varchar(50) NULL,
	[NamePrefix]					varchar(10) NULL,
	[NameFirst]						varchar(50) NULL,
	[NameMiddle]					varchar(50) NULL,
	[NameLast]						varchar(50) NULL,
	[NameSuffix]					varchar(10) NULL,
	[Address1]						varchar(50) NULL,
	[Address2] 						varchar(50) NULL,
	[City]  						varchar(50) NULL,
	[State]  						varchar(50) NULL,
	[Zip]							varchar(10) NULL,
	[County]						varchar(50) NULL,
	[Country]						varchar(50) NULL,
	[AddressEffectiveDate]			smalldatetime NULL,	
	[OverrideEligibilityFlag]		int NULL,
	[OverrideZip]					varchar(10) NULL,
	[OverrideState]					varchar(50) NULL,
	[HomePhone] 					varchar(20) NULL,
	[CellPhone] 					varchar(20) NULL,
	[WorkPhone] 					varchar(20) NULL,
	[WorkPhoneExt] 					varchar(10) NULL,
	[Fax]							varchar(20) NULL,
	[Email]							varchar(50) NULL, 
	[LocationCode2]					varchar(50) NULL, 
	[DivisionCode]					varchar(50) NULL, 
	[DivisionEffectiveDate]			smalldatetime NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOMember ON ArchiveDataIOMember (MemberID, SubscriberID, RelationCode, mapJobID)		--, mapDirectionFlag
-- DROP INDEX IX_ArchiveDataIOMember ON ArchiveDataIOMember

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOMember_MemberID ON ArchiveDataIOMember (mapJobID, mapDirectionFlag, RelationCode) INCLUDE (MemberID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL,
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('ME'),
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
	
	[MemberGUID]					varchar(50) NULL,
	[TestFlag]						int NULL,
	[RelationCode]					varchar(50) NULL,
	[SSN]							varchar(11) NULL,	
	[DependentOrder]				int NULL,
	[BeneficiaryCode]				varchar(50) NULL,
	[VerificationFlag]				int NULL,
	[VerificationEffectiveDate]		smalldatetime NULL,	
	[EmploymentStatusCode]			varchar(50) NULL,
	[EmploymentStatusEffectiveDate]	smalldatetime NULL,
	[MemberStatusCode]				varchar(50) NULL,
	[MemberStatusEffectiveDate]		smalldatetime NULL,
	[ClassCode]						varchar(50) NULL,
	[ClassEffectiveDate]			smalldatetime NULL,
	[LocationCode]					varchar(50) NULL,
	[LocationEffectiveDate]			smalldatetime NULL,
	[DepartmentCode]				varchar(50) NULL,
	[DepartmentEffectiveDate]		smalldatetime NULL,
	[JobTitleCode]					varchar(150) NULL,
	[JobTitleEffectiveDate]			smalldatetime NULL,
	[OccupationCode]				varchar(50) NULL,
	[HoursWorkedPerWeek]			decimal NULL,
	[PayCycleCode]					varchar(50) NULL,
	[PayStatusCode]					varchar(50) NULL,
	[PayCheckFreq]					int NULL,
	[BirthDate]						smalldatetime NULL,
	[BirthState]					varchar(50) NULL,
	[HireDate] 						smalldatetime NULL,
	[RehireDate]					smalldatetime NULL,
	[AdjustedHireDate]				smalldatetime NULL,
	[TerminationDate] 				smalldatetime NULL,
	[RetirementDate] 				smalldatetime NULL,
	[LOABeginDate]					smalldatetime NULL,
	[LOAEndDate]					smalldatetime NULL,
	[LOAStatusCode]					varchar(50) NULL,
	[LOAPayStatusCode]				varchar(50) NULL,
	[LTDBeginDate]					smalldatetime NULL,
	[LTDEndDate]					smalldatetime NULL,
	[DeathDate] 					smalldatetime NULL,
	[DisabledFlag]					int NULL,
	[LoginUserName]					varchar(50) NULL,
	[LoginPassword]					varchar(50) NULL,
	[GenderCode]					varchar(50) NULL,
	[MaritalStatusCode]				varchar(50) NULL,
	[NamePrefix]					varchar(10) NULL,
	[NameFirst]						varchar(50) NULL,
	[NameMiddle]					varchar(50) NULL,
	[NameLast]						varchar(50) NULL,
	[NameSuffix]					varchar(10) NULL,
	[Address1]						varchar(50) NULL,
	[Address2] 						varchar(50) NULL,
	[City]  						varchar(50) NULL,
	[State]  						varchar(50) NULL,
	[Zip]							varchar(10) NULL,
	[County]						varchar(50) NULL,
	[Country]						varchar(50) NULL,
	[AddressEffectiveDate]			smalldatetime NULL,	
	[OverrideEligibilityFlag]		int NULL,
	[OverrideZip]					varchar(10) NULL,
	[OverrideState]					varchar(50) NULL,
	[HomePhone] 					varchar(20) NULL,
	[CellPhone] 					varchar(20) NULL,
	[WorkPhone] 					varchar(20) NULL,
	[WorkPhoneExt] 					varchar(10) NULL,
	[Fax]							varchar(20) NULL,
	[Email]							varchar(50) NULL,
	[LocationCode2]					varchar(50) NULL, 
	[DivisionCode]					varchar(50) NULL, 
	[DivisionEffectiveDate]			smalldatetime NULL,
	 CONSTRAINT [PK_ArchiveDataIOMemberHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberHistory ON ArchiveDataIOMemberHistory (MemberID, SubscriberID, RelationCode, mapJobID)		--, mapDirectionFlag
-- DROP INDEX IX_ArchiveDataIOMemberHistory ON ArchiveDataIOMemberHistory

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOMemberHistory_MemberID ON ArchiveDataIOMemberHistory (mapJobID, mapDirectionFlag, RelationCode) INCLUDE (MemberID)
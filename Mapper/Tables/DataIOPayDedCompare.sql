IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOPayDedCompare]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOPayDedCompare]
	

CREATE TABLE [dbo].[DataIOPayDedCompare](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL DEFAULT ('CI'),
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
		
	[Policy]						varchar(12) NULL,
	[Division]						varchar(04) NULL,
	[MemberID]						varchar(09) NULL,
	[AddressLine1]					varchar(40) NULL,
	[AddressLine2]					varchar(40) NULL,
	[City]							varchar(30) NULL,
	[State]							varchar(05) NULL,
	[Country]						varchar(02) NULL,
	[PostalCode]					varchar(11) NULL,
	[EmailAddress]					varchar(40) NULL,
	[Filler1]						varchar(20) NULL,
	[DivisionQualifier1]			varchar(25) NULL,
	[DivisionQualifier2]			varchar(25) NULL,
	[DivisionQualifier3]			varchar(15) NULL,
	[DivisionQualifier4]			varchar(15) NULL,
	[DivisionQualifier5]			varchar(15) NULL,
	[PriorDivQualifier1]			varchar(25) NULL,
	[PriorDivQualifier2]			varchar(25) NULL,
	[PriorDivQualifier3]			varchar(15) NULL,
	[PriorDivQualifier4]			varchar(15) NULL,
	[PriorDivQualifier5]			varchar(15) NULL,
	[PriorDivision]					varchar(04) NULL,
	[AgencySiteCode]				varchar(10) NULL,
	[Filler2]						varchar(10) NULL,
	[DateOfHire]					smalldatetime NULL,
	[SalaryAmount]					varchar(12) NULL,
	[SalaryMode]					varchar(10) NULL,
	[HoursWorked]					varchar(05) NULL,
	[TerminationDate]				smalldatetime NULL,
	[TerminationReason]				varchar(02) NULL,
	[Filler3]						varchar(20) NULL,
	[NewMemberID]					varchar(09) NULL,
	[EmployeeFirstName]				varchar(15) NULL,
	[EmployeeMiddleName]			varchar(15) NULL,
	[EmployeeLastName]				varchar(25) NULL,
	[EmployeeNameSuffix]			varchar(05) NULL,
	[EmployeeGender]				varchar(01) NULL,
	[EmployeeBirthDate]				smalldatetime NULL,
	[MaritalStatus]					varchar(01) NULL,
	[SpouseFirstName]				varchar(15) NULL,
	[SpouseGender]					varchar(01) NULL,
	[SpouseBirthDate]				smalldatetime NULL,
	[SpouseSSN]						varchar(09) NULL,
	[TobaccoUse]					varchar(01) NULL,
	[TobaccoChangeDate]				smalldatetime NULL,
	[LanguagePreference]			varchar(20) NULL,
	[TaxExemptCode]					varchar(01) NULL,
	[Filler4]						varchar(19) NULL,
	[PayrollQualifier1]				varchar(25) NULL,
	[PayrollQualifier2]				varchar(25) NULL,
	[PayrollQualifier3]				varchar(15) NULL,
	[PayrollQualifier4]				varchar(15) NULL,
	[PayrollQualifier5]				varchar(15) NULL,
	[PayrollFrequency]				varchar(03) NULL,
	[PayrollDeductStart]			smalldatetime NULL,
	[PayrollCoverageStart]			smalldatetime NULL,
	[PayrollDrawAmt]				varchar(12) NULL,
	[Filler5]						varchar(08) NULL,	
	 CONSTRAINT [PK_DataIOPayDedCompare] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)


CREATE CLUSTERED INDEX IX_DataIOPayDedCompare ON DataIOPayDedCompare (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_DataIOPayDedCompare_MemberID ON DataIOPayDedCompare (mapJobID, mapDirectionFlag) INCLUDE (MemberID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOPayDedCompare]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOPayDedCompare]
	

CREATE TABLE [dbo].[ArchiveDataIOPayDedCompare](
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
		
	[Policy]						varchar(12) NULL,
	[Division]						varchar(04) NULL,
	[MemberID]						varchar(09) NULL,
	[AddressLine1]					varchar(40) NULL,
	[AddressLine2]					varchar(40) NULL,
	[City]							varchar(30) NULL,
	[State]							varchar(05) NULL,
	[Country]						varchar(02) NULL,
	[PostalCode]					varchar(11) NULL,
	[EmailAddress]					varchar(40) NULL,
	[Filler1]						varchar(20) NULL,
	[DivisionQualifier1]			varchar(25) NULL,
	[DivisionQualifier2]			varchar(25) NULL,
	[DivisionQualifier3]			varchar(15) NULL,
	[DivisionQualifier4]			varchar(15) NULL,
	[DivisionQualifier5]			varchar(15) NULL,
	[PriorDivQualifier1]			varchar(25) NULL,
	[PriorDivQualifier2]			varchar(25) NULL,
	[PriorDivQualifier3]			varchar(15) NULL,
	[PriorDivQualifier4]			varchar(15) NULL,
	[PriorDivQualifier5]			varchar(15) NULL,
	[PriorDivision]					varchar(04) NULL,
	[AgencySiteCode]				varchar(10) NULL,
	[Filler2]						varchar(10) NULL,
	[DateOfHire]					smalldatetime NULL,
	[SalaryAmount]					varchar(12) NULL,
	[SalaryMode]					varchar(10) NULL,
	[HoursWorked]					varchar(05) NULL,
	[TerminationDate]				smalldatetime NULL,
	[TerminationReason]				varchar(02) NULL,
	[Filler3]						varchar(20) NULL,
	[NewMemberID]					varchar(09) NULL,
	[EmployeeFirstName]				varchar(15) NULL,
	[EmployeeMiddleName]			varchar(15) NULL,
	[EmployeeLastName]				varchar(25) NULL,
	[EmployeeNameSuffix]			varchar(05) NULL,
	[EmployeeGender]				varchar(01) NULL,
	[EmployeeBirthDate]				smalldatetime NULL,
	[MaritalStatus]					varchar(01) NULL,
	[SpouseFirstName]				varchar(15) NULL,
	[SpouseGender]					varchar(01) NULL,
	[SpouseBirthDate]				smalldatetime NULL,
	[SpouseSSN]						varchar(09) NULL,
	[TobaccoUse]					varchar(01) NULL,
	[TobaccoChangeDate]				smalldatetime NULL,
	[LanguagePreference]			varchar(20) NULL,
	[TaxExemptCode]					varchar(01) NULL,
	[Filler4]						varchar(19) NULL,
	[PayrollQualifier1]				varchar(25) NULL,
	[PayrollQualifier2]				varchar(25) NULL,
	[PayrollQualifier3]				varchar(15) NULL,
	[PayrollQualifier4]				varchar(15) NULL,
	[PayrollQualifier5]				varchar(15) NULL,
	[PayrollFrequency]				varchar(03) NULL,
	[PayrollDeductStart]			smalldatetime NULL,
	[PayrollCoverageStart]			smalldatetime NULL,
	[PayrollDrawAmt]				varchar(12) NULL,
	[Filler5]						varchar(08) NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOPayDedCompare ON ArchiveDataIOPayDedCompare (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOPayDedCompare_MemberID ON ArchiveDataIOPayDedCompare (mapJobID, mapDirectionFlag) INCLUDE (MemberID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOPayDedCompareHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOPayDedCompareHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOPayDedCompareHistory](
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
		
	[Policy]						varchar(12) NULL,
	[Division]						varchar(04) NULL,
	[MemberID]						varchar(09) NULL,
	[AddressLine1]					varchar(40) NULL,
	[AddressLine2]					varchar(40) NULL,
	[City]							varchar(30) NULL,
	[State]							varchar(05) NULL,
	[Country]						varchar(02) NULL,
	[PostalCode]					varchar(11) NULL,
	[EmailAddress]					varchar(40) NULL,
	[Filler1]						varchar(20) NULL,
	[DivisionQualifier1]			varchar(25) NULL,
	[DivisionQualifier2]			varchar(25) NULL,
	[DivisionQualifier3]			varchar(15) NULL,
	[DivisionQualifier4]			varchar(15) NULL,
	[DivisionQualifier5]			varchar(15) NULL,
	[PriorDivQualifier1]			varchar(25) NULL,
	[PriorDivQualifier2]			varchar(25) NULL,
	[PriorDivQualifier3]			varchar(15) NULL,
	[PriorDivQualifier4]			varchar(15) NULL,
	[PriorDivQualifier5]			varchar(15) NULL,
	[PriorDivision]					varchar(04) NULL,
	[AgencySiteCode]				varchar(10) NULL,
	[Filler2]						varchar(10) NULL,
	[DateOfHire]					smalldatetime NULL,
	[SalaryAmount]					varchar(12) NULL,
	[SalaryMode]					varchar(10) NULL,
	[HoursWorked]					varchar(05) NULL,
	[TerminationDate]				smalldatetime NULL,
	[TerminationReason]				varchar(02) NULL,
	[Filler3]						varchar(20) NULL,
	[NewMemberID]					varchar(09) NULL,
	[EmployeeFirstName]				varchar(15) NULL,
	[EmployeeMiddleName]			varchar(15) NULL,
	[EmployeeLastName]				varchar(25) NULL,
	[EmployeeNameSuffix]			varchar(05) NULL,
	[EmployeeGender]				varchar(01) NULL,
	[EmployeeBirthDate]				smalldatetime NULL,
	[MaritalStatus]					varchar(01) NULL,
	[SpouseFirstName]				varchar(15) NULL,
	[SpouseGender]					varchar(01) NULL,
	[SpouseBirthDate]				smalldatetime NULL,
	[SpouseSSN]						varchar(09) NULL,
	[TobaccoUse]					varchar(01) NULL,
	[TobaccoChangeDate]				smalldatetime NULL,
	[LanguagePreference]			varchar(20) NULL,
	[TaxExemptCode]					varchar(01) NULL,
	[Filler4]						varchar(19) NULL,
	[PayrollQualifier1]				varchar(25) NULL,
	[PayrollQualifier2]				varchar(25) NULL,
	[PayrollQualifier3]				varchar(15) NULL,
	[PayrollQualifier4]				varchar(15) NULL,
	[PayrollQualifier5]				varchar(15) NULL,
	[PayrollFrequency]				varchar(03) NULL,
	[PayrollDeductStart]			smalldatetime NULL,
	[PayrollCoverageStart]			smalldatetime NULL,
	[PayrollDrawAmt]				varchar(12) NULL,
	[Filler5]						varchar(08) NULL,
	 CONSTRAINT [PK_ArchiveDataIOPayDedCompareHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOPayDedCompareHistory ON ArchiveDataIOPayDedCompareHistory (MemberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOPayDedCompareHistory_MemberID ON ArchiveDataIOPayDedCompareHistory (mapJobID, mapDirectionFlag) INCLUDE (MemberID)

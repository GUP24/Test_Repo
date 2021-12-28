IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[bSwiftImport]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[bSwiftImport]
	

CREATE TABLE [dbo].[bSwiftImport](
	[mapRecordID]						[bigint] IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]					[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]							int NOT NULL,
	[mapJobRunLogID]					int NOT NULL,
	[mapDirectionFlag]					int NOT NULL,
	[mapSystemID]						int NOT NULL,
	[mapClientID]						int NOT NULL,
	[mapRecordType]						varchar(10) NULL,
	[mapActionCode]						varchar(10) NULL,
	[mapErrorCode]						int NULL,
	
	[ImportTypeCode]					varchar(100) NULL,
	[GroupNumber]						varchar(30) NULL,
	[UserID]							varchar(20) NULL,
	[EmployeeID]						varchar(25) NULL,
	[UserName]							varchar(25) NULL,
	[Relation]							varchar(2) NULL,
	[FirstName]							varchar(30) NULL,
	[LastName]							varchar(30) NULL,
	[BenefitClassCode]					varchar(30) NULL,
	[BenefitClassDate]					varchar(25) NULL,
	[CompensationDate]					varchar(25) NULL,
	[Salary]							varchar(12) NULL,
	[HoursPerWeek]						varchar(10) NULL,
	[MiddleInitial]						varchar(1) NULL,
	[Suffix]							varchar(6) NULL,
	[SSN]								varchar(11) NULL,
	[DateOfBirth]						varchar(25) NULL,
	[Gender]							varchar(1) NULL,
	[Disabled]							varchar(1) NULL,
	[MaritalStatus]						varchar(2) NULL,
	[HireDate]							varchar(25) NULL,
	[RehireDate]						varchar(25) NULL,
	[TimeStatus]						varchar(2) NULL,
	[PayFrequency]						varchar(40) NULL,
	[AddressEffectiveDate]				varchar(25) NULL,
	[HomeAddress1]						varchar(50) NULL,
	[HomeAddress2]						varchar(50) NULL,
	[City]								varchar(40) NULL,
	[State]								varchar(2) NULL,
	[Zip]								varchar(10) NULL,
	[HomePhone]							varchar(24) NULL,
	[LOAStartDate]						varchar(25) NULL,
	[LOAEndDate]						varchar(25) NULL,
	[DepartmentCode]					varchar(40) NULL,
	[EmploymentStatus]					varchar(2) NULL,
	[EmploymentStatusEffectiveDate]		varchar(25) NULL,
	[TerminationReason]					varchar(2) NULL,
	[TerminationDate]					varchar(25) NULL,
	[Field1]							varchar(40) NULL,
	[Field2]							varchar(40) NULL,
	[DropDown1]							varchar(90) NULL,
	[DropDown2]							varchar(90) NULL,
	[LocationCode]						varchar(40) NULL,
	[TesterYN]							varchar(1) NULL,
	[AutoEnroll]						varchar(1) NULL,
	[ImportOption]						varchar(2) NULL,	
	
 CONSTRAINT [PK_bSwiftImport] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)
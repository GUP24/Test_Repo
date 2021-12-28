if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_EmployeeStatusHistoryView]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_EmployeeStatusHistoryView]
if exists (select * from sysobjects where id = object_id(N'[eeMapper].[Rpt_EmployeeStatusHistoryView]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [eeMapper].[Rpt_EmployeeStatusHistoryView]
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

/**************************************************************************************************
FOR:		Employee Status History View
CAMPUS VERSION:	4.5.01
DATE CREATED:	[3/18/02]
AUTHOR: 	[Wil Wong]
DESCRIPTION:	History of a Person
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/6/02		JChospail	Remove restricting by AdminID logic as PersonsID is unique accross companies
				Org values come from PersonOrgValue and PersonOrgDateValue tables. Also Salary comes from PersonSalaryValue table
				Emloyer Status should be picked from custom table
04/16/2003	sdarisipudi	Modified for Ver5.0
09/30/2003    	kbeke 		Correct ordering for all history tables is HistoryDataChangeDate Desc, UpdateNumber desc
01/09/2004    	scudd 		Changed query to get changes that are made to other tables with no corresponding change in PersonsHistory
03/19/2004	njohnson	Added PersonAdditionalInfoHistory and PersonOrgDateValueHistory to the union query. TD#42.
08/31/2004	yogesh		changed the logon name text to 'System Process' if AuditLogonID in (-5,-9) 
													' Interface Load' if AuditLogonID = -99
													'System Admin' for all other AuditLogonID's
09/14/2004	CKnight		TD #1590 and #1591 - Added employersID as join criteria for employerPersonStatus table
***************************************************************************************************/


CREATE  PROCEDURE [dbo].Rpt_EmployeeStatusHistoryView
(@PersonsID int, @AdministrationID int)
AS
Set nocount on
CREATE TABLE #PersonTemp(
	[RecordID] [int],
	[PersonsID] [int] ,
	[EmployersID] [int] ,
	[EmployersLocationID] [int] ,
	[eeSalutationID] [int] ,
	[FirstName] [varchar] (50) ,
	[MiddleName] [varchar] (15) ,
	[LastName] [varchar] (50) ,
	[NameSuffix] [varchar] (5) ,
	[eeGenderID] [int]  ,
	[SSN] [char] (11) ,
	[TaxID] [char] (11) ,
	[DateOfBirth] [smalldatetime] ,
	[BirthState] [char] (2) ,
	[eeMaritalStatusID] [int],
	[Title] [varchar] (50) ,
	[Department] [varchar] (50) ,
	[Address] [varchar] (50) ,
	[Address2] [varchar] (50) ,
	[City] [varchar] (40) ,
	[State] [char] (2) ,
	[Zip] [varchar] (10) ,
	[County] [varchar] (50) ,
	[Country] [varchar] (50) ,
	[HomePhone] [varchar] (20),
	[WorkPhone] [varchar] (20),
	[CellularPhone] [varchar] (20) ,
	[Fax] [varchar] (20) ,
	[Email] [varchar] (50) ,
	[OccupationCode] [varchar] (50) ,
	[OverrideEligibilityFlag] [tinyint] ,
	[OverrideZip] [varchar] (10) ,
	[OverrideState] [char] (2) ,
	[HandiCapStatus] [tinyint] ,
	[eeClassID] [int] ,
	[PreviouseeClassID] [int] ,
	[eePersonStatusID] [int] ,
	[PayCycleID] [int] ,
	[HoursWorkedPerWeek] [decimal](18, 2) ,
	[PayCheckFreq] [int] ,
	[HireDate] [smalldatetime] ,
	[LocationChangeDate] [smalldatetime] ,
	[AddressChangeDate] [smalldatetime] ,
	[AdjustedHireDate] [smalldatetime] ,
	[TerminationDate] [smalldatetime] ,
	[LastTerminationDate] [smalldatetime] ,
	[RetirementDate] [smalldatetime] ,
	[LeaveofAbsenceDate] [smalldatetime] ,
	[LeaveofAbsenceReturnDate] [smalldatetime] ,
	[LTDDate] [smalldatetime] ,
	[LTDReturnDate] [smalldatetime] ,
	[DeathDate] [smalldatetime]  ,
	[ClassDate] [smalldatetime] ,
	[UserName] [varchar] (50) ,
	[LogonID] [int] ,
	[LeaveOfAbsenceReason] [varchar] (64) ,
	[TerminationReason] [varchar] (64) ,
	[MedicareABeginDate] [smalldatetime],
	[MedicareAEndDate] [smalldatetime] ,
	[MedicareBBegindate] [smalldatetime] ,
	[MedicareBEndDate] [smalldatetime] ,
	[MedicareNumber] [varchar] (18) ,
	[MedicareReason] [varchar] (255) ,
	[HCEFlag] [tinyint] ,
	[SSNFlag] [tinyint] ,
	[IVRPin] [varchar] (8) ,
	[EmployerKey] [varchar] (30),
	[AuditLogonID] [int] ,
	[HistoryDataChangeDate] [smalldatetime],
    [UpdateNumber] [money],
	[Salary1Value] [decimal](18, 2) ,
	[Salary2Value] [decimal](18, 2) ,
	[Salary3Value] [decimal](18, 2) ,
	[Salary4Value] [decimal](18, 2) ,
	[Salary5Value] [decimal](18, 2) ,
	[Salary6Value] [decimal](18, 2) ,
	[Salary7Value] [decimal](18, 2) ,
	[OrgField1ID] [int] ,
	[OrgField2ID] [int] ,
	[OrgField3ID] [int] ,
	[OrgField4ID] [int] ,
	[OrgField5ID] [int] ,
	[OrgField6ID] [int] ,
	[OrgField7ID] [int] ,
	[OrgField8ID] [int] ,
	[OrgField9ID] [int] ,
	[OrgDate1] [smalldatetime] ,
	[OrgDate2] [smalldatetime] ,
	[OrgDate3] [smalldatetime] ,
	[OrgDate4] [smalldatetime] ,
	[OrgDate5] [smalldatetime] ,
	[InfoField1] [varchar] (200) ,
	[InfoField2] [varchar] (200) ,
	[InfoField3] [varchar] (200) ,
	[InfoField4] [varchar] (200) ,
	[InfoField5] [varchar] (200) ,
	[InfoField6] [varchar] (200) ,
	[InfoField7] [varchar] (200) ,
	[InfoField8] [varchar] (200) ,
	[InfoField9] [varchar] (200) ,
	[EthnicCode] [int] ,
	[CitizenshipStatus] [int] ,
	[HealthRelatedCode] [int] ,
	[Height] [decimal](18, 2) ,
	[Weight] [decimal](18, 2) ,
	[SameMailingAddressFlag] [tinyint] ,
	[MailingAddress] [varchar] (50) ,
	[MailingAddress1] [varchar] (50) ,
	[MailingCity] [varchar] (40) ,
	[MailingState] [char] (2) ,
	[MailingZip] [varchar] (10) ,
	[MailingCounty] [varchar] (50) ,
	[MailingCountry] [varchar] (50) )
--Select * from #PersonTemp
--Drop Table #PersonTemp

Declare @S1 Decimal(18,2), @S2 Decimal(18,2), @S3 Decimal(18,2), @S4 Decimal(18,2), @S5 Decimal(18,2), @S6 Decimal(18,2), @S7 Decimal(18,2),
	@O1 Int, @O2 Int, @O3 Int, @O4 Int, @O5 Int, @O6 Int, @O7 Int, @O8 Int, @O9 Int,
	@OD1 SmallDateTime, @OD2 SmallDateTime, @OD3 SmallDateTime, @OD4 SmallDateTime, @OD5 SmallDateTime,
	@I1 varchar(200), @I2 varchar(200), @I3 varchar(200), @I4 varchar(200), @I5 varchar(200), @I6 varchar(200),
	@I7 varchar(200), @I8 varchar(200), @EC int, @CS int, @HRC int, @SMAF int, @MA varchar(50), @MA1 varchar(50),
	@MC varchar(40), @MS char(2), @MZ varchar(10), @Mcounty varchar(50), @Mcountry	varchar(50), @H Decimal(18,2),
	@W Decimal(18,2), @RecID int, @I9 varchar(200), @ChangeDate datetime, @ThisChangeDate datetime,
	@ThisChangeUserID int, @ChangeUserID int


/*--------------------------------------------------------------------------------------------------
 Rewrote this whole section to make the history report work when changes are
 made to salary, info, and org tables with no corresponding change in persons - Steven C. 1/09/04
--------------------------------------------------------------------------------------------------*/

-- Get all unique change dates made across all 4 of these tables.  Note: the Union query
Declare Csr_ChangeDates Cursor FAST_FORWARD for
	(select historydatachangedate from personshistory where personsid = @PersonsID
	union
	select historydatachangedate from personsalaryvaluehistory where personsid = @PersonsID
	union
	select historydatachangedate from PersonInfoValueHistory where personsid = @PersonsID
	union
	select historydatachangedate from PersonOrgValueHistory where personsid = @PersonsID 
	union
	select historydatachangedate from PersonOrgDateValueHistory where personsid = @PersonsID
	union
	select historydatachangedate from PersonAdditionalInfoHistory where personsid = @PersonsID)  order by historydatachangedate Desc

-- Go through every unique change date/time and get the latest values from each table as of that date/time.
Open Csr_ChangeDates
Fetch Next from Csr_ChangeDates into @ChangeDate
Set @RecID = 1
while @@Fetch_Status=0
	Begin
		Insert into #PersonTemp ([RecordID], [PersonsID], [EmployersID], [EmployersLocationID], [eeSalutationID], [FirstName],
		[MiddleName], [LastName], [NameSuffix], [eeGenderID], [SSN], [TaxID], [DateOfBirth], [BirthState], [eeMaritalStatusID],
		[Title], [Department], [Address], [Address2], [City], [State], [Zip], [County], [Country], [HomePhone], [WorkPhone],
		[CellularPhone], [Fax], [Email], [OccupationCode], [OverrideEligibilityFlag], [OverrideZip], [OverrideState],
		[HandiCapStatus], [eeClassID], [PreviouseeClassID], [eePersonStatusID], [PayCycleID], [HoursWorkedPerWeek],
		[PayCheckFreq], [HireDate], [LocationChangeDate], [AddressChangeDate], [AdjustedHireDate], [TerminationDate],
		[LastTerminationDate], [RetirementDate], [LeaveofAbsenceDate], [LeaveofAbsenceReturnDate], [LTDDate],
		[LTDReturnDate], [DeathDate], [ClassDate], [UserName], [LogonID], [LeaveOfAbsenceReason], [TerminationReason],
		[MedicareABeginDate], [MedicareAEndDate], [MedicareBBegindate], [MedicareBEndDate], [MedicareNumber],
		[MedicareReason], [HCEFlag], [SSNFlag], [IVRPin], [EmployerKey], [AuditLogonID], [HistoryDataChangeDate], [UpdateNumber])
		Select top 1 @RecID, [PersonsID], [EmployersID], [EmployersLocationID], [eeSalutationID], [FirstName],
		[MiddleName], [LastName], [NameSuffix], [eeGenderID], [SSN], [TaxID], [DateOfBirth], [BirthState], [eeMaritalStatusID],
		[Title], [Department], [Address], [Address2], [City], [State], [Zip], [County], [Country], [HomePhone], [WorkPhone],
		[CellularPhone], [Fax], [Email], [OccupationCode], [OverrideEligibilityFlag], [OverrideZip], [OverrideState],
		[HandiCapStatus], [eeClassID], [PreviouseeClassID], [eePersonStatusID], [PayCycleID], [HoursWorkedPerWeek],
		[PayCheckFreq], [HireDate], [LocationChangeDate], [AddressChangeDate], [AdjustedHireDate], [TerminationDate],
		[LastTerminationDate], [RetirementDate], [LeaveofAbsenceDate], [LeaveofAbsenceReturnDate], [LTDDate],
		[LTDReturnDate], [DeathDate], [ClassDate], [UserName], [LogonID], [LeaveOfAbsenceReason], [TerminationReason],
		[MedicareABeginDate], [MedicareAEndDate], [MedicareBBegindate], [MedicareBEndDate], [MedicareNumber],
		[MedicareReason], [HCEFlag], [SSNFlag], [IVRPin], [EmployerKey], [AuditLogonID], @ChangeDate, [UpdateNumber]
		From PersonsHistory
		Where PersonsID = @PersonsID and HistoryDataChangeDate <= @ChangeDate
		Order By HistoryDataChangeDate Desc, UpdateNumber Desc

		--Salary history
		Select 		Top 1 @S1=[Salary1Value], @S2=[Salary2Value], @S3=[Salary3Value], @S4=[Salary4Value],
				@S5=[Salary5Value], @S6=[Salary6Value], @S7=[Salary7Value],
				@ThisChangeDate=[HistoryDataChangeDate], @ThisChangeUserID=[AuditLogonID]
		From 		PersonsalaryvalueHistory
		Where 		PersonsID = @PersonsID  and HistoryDataChangeDate <= @ChangeDate
		Order By	HistoryDataChangeDate Desc, UpdateNumber Desc

		if (@ThisChangeDate = @ChangeDate)
			Begin
				Update	#PersonTemp
				Set	[Salary1Value]=@S1, [Salary2Value]=@S2, [Salary3Value]=@S3, [Salary4Value]=@S4,
					[Salary5Value]=@S5, [Salary6Value]=@S6, [Salary7Value]=@S7,
					HistoryDataChangeDate=@ThisChangeDate, AuditLogonID=@ThisChangeUserID
				Where	RecordID = @RecID
			End
		Else
			Begin
				Update	#PersonTemp
				Set	[Salary1Value]=@S1, [Salary2Value]=@S2, [Salary3Value]=@S3, [Salary4Value]=@S4,
					[Salary5Value]=@S5, [Salary6Value]=@S6, [Salary7Value]=@S7
				Where	RecordID = @RecID
			End


		--PersonOrgValue history
		Select		Top 1 @O1=[OrgField1ID], @O2=[OrgField2ID], @O3=[OrgField3ID], @O4=[OrgField4ID], @O5=[OrgField5ID],
				@O6=[OrgField6ID], @O7=[OrgField7ID], @O8=[OrgField8ID], @O9=[OrgField9ID],
				@ThisChangeDate=[HistoryDataChangeDate], @ThisChangeUserID=[AuditLogonID]
		From 		PersonOrgValueHistory
		Where 		PersonsID = @PersonsID  and HistoryDataChangeDate <= @ChangeDate
		Order By	HistoryDataChangeDate Desc, UpdateNumber desc

		if (@ThisChangeDate = @ChangeDate)
			Begin
				Update	#PersonTemp
				Set	[OrgField1ID]=@O1, [OrgField2ID]=@O2, [OrgField3ID]=@O3, [OrgField4ID]=@O4, [OrgField5ID]=@O5,
					[OrgField6ID]=@O6, [OrgField7ID]=@O7, [OrgField8ID]=@O8, [OrgField9ID]=@O9,
					HistoryDataChangeDate=@ThisChangeDate, AuditLogonID=@ThisChangeUserID
				Where	RecordID = @RecID
			End
		Else
			Begin
				Update	#PersonTemp
				Set	[OrgField1ID]=@O1, [OrgField2ID]=@O2, [OrgField3ID]=@O3, [OrgField4ID]=@O4, [OrgField5ID]=@O5,
					[OrgField6ID]=@O6, [OrgField7ID]=@O7, [OrgField8ID]=@O8, [OrgField9ID]=@O9
				Where	RecordID = @RecID
			End

		--PersonOrgDateValue History
		Select		Top 1 @OD1=[OrgDate1], @OD2=[OrgDate2], @OD3=[OrgDate3], @OD4=[OrgDate4], @OD5=[OrgDate5],
				@ThisChangeDate=[HistoryDataChangeDate], @ThisChangeUserID=[AuditLogonID]
		From		PersonOrgDateValueHistory
		Where 		PersonsID = @PersonsID  and HistoryDataChangeDate <= @ChangeDate
		Order By	HistoryDataChangeDate Desc, UpdateNumber desc

		if (@ThisChangeDate = @ChangeDate)
			Begin
				Update	#PersonTemp
				Set	[OrgDate1]=@OD1, [OrgDate2]=@OD2, [OrgDate3]=@OD3, [OrgDate4]=@OD4, [OrgDate5]=@OD5,
					HistoryDataChangeDate=@ThisChangeDate, AuditLogonID=@ThisChangeUserID
				Where	RecordID = @RecID
			End
		Else
			Begin
				Update	#PersonTemp
				Set	[OrgDate1]=@OD1, [OrgDate2]=@OD2, [OrgDate3]=@OD3, [OrgDate4]=@OD4, [OrgDate5]=@OD5
				Where	RecordID = @RecID
			End

		--PersonInfoValue History
		Select		Top 1 @I1=[InfoField1], @I2=[InfoField2], @I3=[InfoField3], @I4=[InfoField4], @I5=[InfoField5], @I6=[InfoField6],
				@I7=[InfoField7], @I8=[InfoField8], @ThisChangeDate=[HistoryDataChangeDate], @ThisChangeUserID=[AuditLogonID]
		From		PersonInfoValueHistory
		Where 		PersonsID = @PersonsID  and HistoryDataChangeDate <= @ChangeDate
		Order By	HistoryDataChangeDate Desc, UpdateNumber desc

		if (@ThisChangeDate = @ChangeDate)
			Begin
				Update	#PersonTemp
				Set	[InfoField1]= @I1, [InfoField2]= @I2, [InfoField3]= @I3, [InfoField4]= @I4, [InfoField5]= @I5,
					[InfoField6]= @I6, [InfoField7]= @I7, [InfoField8]= @I8, [InfoField9]= @I9,
					HistoryDataChangeDate=@ThisChangeDate, AuditLogonID=@ThisChangeUserID
				Where	RecordID = @RecID
			End
		Else
			Begin
				Update	#PersonTemp
				Set	[InfoField1]= @I1, [InfoField2]= @I2, [InfoField3]= @I3, [InfoField4]= @I4, [InfoField5]= @I5,
					[InfoField6]= @I6, [InfoField7]= @I7, [InfoField8]= @I8, [InfoField9]= @I9
				Where	RecordID = @RecID
			End

		--PersonAdditionalInfo History
		Select		Top 1 @EC=[EthnicCode], @CS=[CitizenshipStatus], @HRC=[HealthRelatedCode], @H=[Height], @W=[Weight],
				@SMAF=[SameMailingAddressFlag], @MA=[MailingAddress], @MA1=[MailingAddress1], @MC=[MailingCity],
				@MS=[MailingState], @MZ=[MailingZip], @Mcounty=[MailingCounty], @MCountry=[MailingCountry],
				@ThisChangeDate=[HistoryDataChangeDate], @ThisChangeUserID=[AuditLogonID]
		From		PersonAdditionalInfoHistory
		Where 		PersonsID = @PersonsID  and HistoryDataChangeDate <= @ChangeDate
		Order By	HistoryDataChangeDate Desc, UpdateNumber desc

		if (@ThisChangeDate = @ChangeDate)
			Begin
				Update 	#PersonTemp
				Set	[EthnicCode]=@EC, [CitizenshipStatus]=@CS, [HealthRelatedCode]=@HRC, [Height]=@H,
					[Weight]=@W, [SameMailingAddressFlag]=@SMAF, [MailingAddress]=@MA,
					[MailingAddress1]=@MA1, [MailingCity]=@MC, [MailingState]=@MS, [MailingZip]=@MZ,
					[MailingCounty]=@Mcounty, [MailingCountry]=@Mcountry,
					HistoryDataChangeDate=@ThisChangeDate, AuditLogonID=@ThisChangeUserID
				Where	RecordID=@RecID
			End
		Else
			Begin
				Update 	#PersonTemp
				Set	[EthnicCode]=@EC, [CitizenshipStatus]=@CS, [HealthRelatedCode]=@HRC, [Height]=@H,
					[Weight]=@W, [SameMailingAddressFlag]=@SMAF, [MailingAddress]=@MA,
					[MailingAddress1]=@MA1, [MailingCity]=@MC, [MailingState]=@MS, [MailingZip]=@MZ,
					[MailingCounty]=@Mcounty, [MailingCountry]=@Mcountry
				Where	RecordID=@RecID
			End

		Fetch Next from Csr_ChangeDates into @ChangeDate
		Set @RecID = @RecID + 1
	End

Close Csr_ChangeDates
Deallocate Csr_ChangeDates

/*  The old way...
Declare currP1 cursor  for
	Select PersonsID , UpdateNumber, HistoryDataChangeDate from PersonsHistory where PersonsID = @PersonsID order by
		HistoryDataChangeDate desc, UpdateNumber desc
open currP1
Fetch Next from currP1 into @P, @UpNum, @Hist
Set @RecID = 1
while @@Fetch_Status =0
	Begin
	Insert into #PersonTemp ([RecordID], [PersonsID] , [EmployersID] ,[EmployersLocationID] ,[eeSalutationID] ,[FirstName] ,
	[MiddleName] ,[LastName] ,[NameSuffix] ,[eeGenderID] ,[SSN] ,[TaxID] ,[DateOfBirth] ,[BirthState] ,[eeMaritalStatusID] ,
	[Title] ,[Department] ,[Address] ,[Address2] ,[City] ,[State] ,[Zip] ,[County] ,[Country] ,[HomePhone] ,[WorkPhone] ,
	[CellularPhone] ,[Fax] ,[Email] ,[OccupationCode] ,[OverrideEligibilityFlag] ,[OverrideZip] ,[OverrideState] ,
	[HandiCapStatus] ,[eeClassID] ,[PreviouseeClassID] ,[eePersonStatusID] ,[PayCycleID] ,[HoursWorkedPerWeek] ,
	[PayCheckFreq] ,[HireDate] ,[LocationChangeDate] ,[AddressChangeDate] ,[AdjustedHireDate] ,[TerminationDate] ,
	[LastTerminationDate] ,	[RetirementDate] ,[LeaveofAbsenceDate] ,[LeaveofAbsenceReturnDate] ,[LTDDate] ,
	[LTDReturnDate] ,[DeathDate] ,[ClassDate] ,[UserName] ,[LogonID] ,[LeaveOfAbsenceReason] ,[TerminationReason] ,
	[MedicareABeginDate] ,[MedicareAEndDate] ,[MedicareBBegindate] ,[MedicareBEndDate] ,[MedicareNumber] ,
	[MedicareReason] ,[HCEFlag] ,[SSNFlag] ,[IVRPin] ,[EmployerKey], [AuditLogonID] ,[HistoryDataChangeDate], [UpdateNumber])
	Select 	@RecID , [PersonsID] , [EmployersID] ,[EmployersLocationID] ,[eeSalutationID] ,[FirstName] ,
	[MiddleName] ,[LastName] ,[NameSuffix] ,[eeGenderID] ,[SSN] ,[TaxID] ,[DateOfBirth] ,[BirthState] ,[eeMaritalStatusID] ,
	[Title] ,[Department] ,[Address] ,[Address2] ,[City] ,[State] ,[Zip] ,[County] ,[Country] ,[HomePhone] ,[WorkPhone] ,
	[CellularPhone] ,[Fax] ,[Email] ,[OccupationCode] ,[OverrideEligibilityFlag] ,[OverrideZip] ,[OverrideState] ,
	[HandiCapStatus] ,[eeClassID] ,[PreviouseeClassID] ,[eePersonStatusID] ,[PayCycleID] ,[HoursWorkedPerWeek] ,
	[PayCheckFreq] ,[HireDate] ,[LocationChangeDate] ,[AddressChangeDate] ,[AdjustedHireDate] ,[TerminationDate] ,
	[LastTerminationDate] ,	[RetirementDate] ,[LeaveofAbsenceDate] ,[LeaveofAbsenceReturnDate] ,[LTDDate] ,
	[LTDReturnDate] ,[DeathDate] ,[ClassDate] ,[UserName] ,[LogonID] ,[LeaveOfAbsenceReason] ,[TerminationReason] ,
	[MedicareABeginDate] ,[MedicareAEndDate] ,[MedicareBBegindate] ,[MedicareBEndDate] ,[MedicareNumber] ,
	[MedicareReason] ,[HCEFlag] ,[SSNFlag] ,[IVRPin] ,[EmployerKey] , [AuditLogonID] ,[HistoryDataChangeDate], [UpdateNumber]
    from PersonsHistory
	Where PersonsID = @P  and UpdateNumber = @UpNum and datediff(mi, @Hist , HistoryDataChangeDate) = 0
	-- Salary Value
	Select 	Top 1 @S1 = [Salary1Value] ,@S2 = [Salary2Value] ,@S3 = [Salary3Value] ,@S4 = [Salary4Value] ,@S5 = [Salary5Value] ,
		@S6 = [Salary6Value] ,@S7 = [Salary7Value]
	From 	PersonsalaryvalueHistory
	Where 	PersonsID = @P  and datediff(mi, HistoryDataChangeDate, @Hist ) >= 0
	Order By HistoryDataChangeDate Desc, UpdateNumber desc    -- kbeke 09/30/2003 Correct ordering for all history tables is HistoryDataChangeDate Desc, UpdateNumber desc

	Update #PersonTemp
	Set 	[Salary1Value] = @S1 ,
		[Salary2Value] = @S2,
		[Salary3Value] = @S3,
		[Salary4Value] = @S4,
		[Salary5Value] = @S5,
		[Salary6Value] = @S6,
		[Salary7Value] = @S7
	Where RecordID = @RecID

	Select	Top 1 @O1 = [OrgField1ID] ,	@O2 = [OrgField2ID] ,	@O3 = [OrgField3ID] ,	@O4 = [OrgField4ID] ,	@O5 = [OrgField5ID] ,
		@O6 = [OrgField6ID] ,	@O7 = [OrgField7ID] ,	@O8 = [OrgField8ID] ,	@O9 = [OrgField9ID]
	From 	PersonOrgValueHistory
	Where 	PersonsID = @P  and datediff(mi, HistoryDataChangeDate, @Hist ) >= 0
	Order By HistoryDataChangeDate Desc, UpdateNumber desc    -- kbeke 09/30/2003 Correct ordering for all history tables is HistoryDataChangeDate Desc, UpdateNumber desc

	Update #PersonTemp
	Set 	[OrgField1ID] = @O1 ,
		[OrgField2ID] = @O2,
		[OrgField3ID] = @O3,
		[OrgField4ID] = @O4,
		[OrgField5ID] = @O5,
		[OrgField6ID] = @O6,
		[OrgField7ID] = @O7,
		[OrgField8ID] = @O8,
		[OrgField9ID] = @O9
	Where RecordID = @RecID

	Select Top 1 @OD1 = [OrgDate1] ,@OD2 = [OrgDate2] ,@OD3 = [OrgDate3] ,@OD4 = [OrgDate4] ,@OD5 = [OrgDate5]
	From 	PersonOrgDateValueHistory
	Where 	PersonsID = @P  and datediff(mi, HistoryDataChangeDate, @Hist ) >= 0
	Order By HistoryDataChangeDate Desc, UpdateNumber desc    -- kbeke 09/30/2003 Correct ordering for all history tables is HistoryDataChangeDate Desc, UpdateNumber desc

	Update #PersonTemp
	Set 	[OrgDate1] = @OD1,
		[OrgDate2] = @OD2,
		[OrgDate3] = @OD3,
		[OrgDate4] = @OD4,
		[OrgDate5] = @OD5
	Where RecordID = @RecID

	Select 	Top 1 @I1 = [InfoField1] , @I2 = [InfoField2] , @I3 = [InfoField3] ,@I4 = [InfoField4] ,@I5 = [InfoField5] ,@I6 = [InfoField6] ,
		@I7 = [InfoField7] ,@I8 = [InfoField8]
	From 	PersonInfoValueHistory
	Where 	PersonsID = @P  and datediff(mi, HistoryDataChangeDate, @Hist ) >= 0
	Order By HistoryDataChangeDate Desc, UpdateNumber desc    -- kbeke 09/30/2003 Correct ordering for all history tables is HistoryDataChangeDate Desc, UpdateNumber desc

	Update #PersonTemp
	Set 	[InfoField1]= @I1,
		[InfoField2]= @I2,
		[InfoField3]= @I3,
		[InfoField4]= @I4,
		[InfoField5]= @I5,
		[InfoField6]= @I6,
		[InfoField7]= @I7,
		[InfoField8]= @I8,
		[InfoField9]= @I9
	Where RecordID = @RecID

	Select	Top 1 @EC = [EthnicCode] ,@CS = [CitizenshipStatus] , @HRC = [HealthRelatedCode] ,@H = [Height], @W = [Weight] ,
		@SMAF = [SameMailingAddressFlag] ,@MA = [MailingAddress] , @MA1 = [MailingAddress1] ,@MC = [MailingCity] ,
		@MS = [MailingState] ,@MZ = [MailingZip] ,@Mcounty = [MailingCounty] ,	@MCountry = [MailingCountry]
	From 	PersonAdditionalInfoHistory
	Where 	PersonsID = @P  and datediff(mi, HistoryDataChangeDate, @Hist ) >= 0
	Order By HistoryDataChangeDate Desc, UpdateNumber desc    -- kbeke 09/30/2003 Correct ordering for all history tables is HistoryDataChangeDate Desc, UpdateNumber desc

	Update 	#PersonTemp
	Set	[EthnicCode] = @EC,
		[CitizenshipStatus] =@CS,
		[HealthRelatedCode] =@HRC,
		[Height] = @H,
		[Weight] =@W,
		[SameMailingAddressFlag] = @SMAF,
		[MailingAddress] = @MA,
		[MailingAddress1] = @MA1,
		[MailingCity] = @MC,
		[MailingState] = @MS,
		[MailingZip] = @MZ,
		[MailingCounty] =@Mcounty,
		[MailingCountry] =@Mcountry
	Where RecordID = @RecID
	Set @RecID = @RecID + 1
	Fetch Next from currP1 into @P, @UpNum, @Hist
	end
Close currP1
Deallocate currP1
*/

SELECT DISTINCT	CASE WHEN PH.MiddleName IS NULL THEN PH.LastName + ', ' + PH.FirstName ELSE PH.LastName + ', ' + PH.FirstName + ' ' + PH.MiddleName END AS EmployeeName,
		eeSalutation.Description AS Salutation,
		PH.HistoryDataChangeDate AS ChangeDate,
		(SELECT
			CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = PH.AuditLogonID) IS NOT NULL THEN
				(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = PH.AuditLogonID)
			ELSE
				CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = PH.AuditLogonID) IS NOT NULL THEN
					(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = PH.AuditLogonID)
				When ( PH.AuditLogonID in (-5,-9)) then 'System Process'
				When (PH.AuditLogonID  = -99) then 'Inbound interface feed'
				When (PH.AuditLogonID < 0 and PH.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
				Else 'Unknown'
				END
			END
		) AS ChangedBy,
		PH.SSN,
		PH.PersonsID AS SystemID,
		PH.NameSuffix,
		EmployersLocation.Name AS Location,
		PH.LocationChangeDate,
		eeGender.GenderName AS Gender,
		PH.TaxID,
		eeMaritalStatus.MaritalStatusName AS MaritalStatus,
		PH.DateOfBirth AS BirthDate,
		PH.BirthState,
		PH.Department,
		PH.OccupationCode,
		PH.Title,
		PH.Address AS Street,
		PH.Address2 AS Street2,
		PH.City, 
		PH.State,
		PH.Zip AS ZipCode,
		PH.County,
		PH.Country,
		PH.AddressChangeDate AS AddressChange,
		PH.HomePhone,
		PH.WorkPhone,
		PH.CellularPhone AS MobilePhone,
		PH.Fax AS FaxNumber,
		PH.Email AS EmailAddress,
		PH.OverrideEligibilityFlag AS OverrideFlag,
		Case PH.OverrideEligibilityFlag When 0 Then Null else PH.OverrideZip End As OverrideZip,
		Case PH.OverrideEligibilityFlag When 0 Then Null else PH.OverrideState End As OverrideState,
		CASE PH.HandicapStatus WHEN 0 THEN 'Not Handicap' ELSE 'Handicap' END AS HandicapStatus,
		PH.HoursWorkedPerWeek,
		PH.UserName,
		PH.LogonID,
		PH.LogonID,
		PH.EmployerKey,
		Classes.ClassName,
		PH.ClassDate,
		PreviousClass.ClassName AS PreviousClass,
		EmployerPersonStatus.PersonStatusName  AS PersonStatus,
		PH.HireDate,
		PH.AdjustedHireDate,
		PH.TerminationDate,
		PH.TerminationReason,
		PH.LastTerminationDate,
		PH.RetirementDate,
		PH.LeaveofAbsenceDate AS LOADate,
		PH.LeaveofAbsenceReturnDate AS LOAReturnDate,
		PH.LeaveofAbsenceReason AS LOAReason,
		PH.LTDDate,
		PH.LTDReturnDate,
--select * from persons where 0=1
		PH.DeathDate,
		PH.MedicareABeginDate AS MedicareABegin,
		PH.MedicareAEndDate AS MedicareAEnd,
		PH.MedicareBBeginDate AS MedicareBBegin,
		PH.MedicareBEndDate AS MedicareBEnd,
		PH.MedicareNumber,
		PH.MedicareReason,
		DTLE.ListValue AS EthnicCode,
		DTLC.ListValue AS CitizenShipStatus,
		DTLH.ListValue AS HealthRelatedCode,
		PH.Height,
		PH.Weight,
		PH.MailingAddress,
		PH.MailingAddress1,
		PH.MailingCity,
		PH.MailingCountry,
		PH.MailingCounty,
		PH.MailingState,
		PH.MailingZip,
		PH.SameMailingAddressFlag,
		PH.Salary1Value,
		PH.Salary2Value,
		PH.Salary3Value,
		PH.Salary4Value,
		PH.Salary5Value,
		PH.Salary6Value,
		PH.Salary7Value,
		PayCycle.NbOfPayChecks AS PayCycle,
		PH.PayCheckFreq,
		PH.HCEFlag,
		PH.SSNFlag,
		OrgField1.OrgFieldValue AS OrgField1,
		OrgField2.OrgFieldValue AS OrgField2,
		OrgField3.OrgFieldValue AS OrgField3,
		OrgField4.OrgFieldValue AS OrgField4,
		OrgField5.OrgFieldValue AS OrgField5,
		OrgField6.OrgFieldValue AS OrgField6,
		OrgField7.OrgFieldValue AS OrgField7,
		OrgField8.OrgFieldValue AS OrgField8,
		OrgField9.OrgFieldValue AS OrgField9,
		PH.OrgDate1,
		PH.OrgDate2,
		PH.OrgDate3,
		PH.OrgDate4,
		PH.OrgDate5,
		PH.InfoField1,
		PH.InfoField2,
		PH.InfoField3,
		PH.InfoField4,
		PH.InfoField5,
		PH.InfoField6,
		PH.InfoField7,
		PH.InfoField8,
		PH.InfoField9,
        PH.UpdateNumber

FROM 		#PersonTemp PH
		INNER JOIN EmployersLocation ON PH.EmployersLocationID = EmployersLocation.EmployersLocationID
		INNER JOIN eeGender ON eeGender.eeGenderID = PH.eeGenderID
		INNER JOIN eeMaritalStatus ON eeMaritalStatus.eeMaritalStatusID = PH.eeMaritalStatusID
		INNER JOIN eeSalutation ON eeSalutation.eeSalutationID = PH.eeSalutationID
		INNER JOIN EmployerPersonStatus ON EmployerPersonStatus.eePersonStatusID = PH.eePersonStatusID -- 8/6/02
			AND EmployerPersonStatus.employersID = PH.employersID
		LEFT JOIN PayCycle ON PayCycle.PayCycleID = PH.PayCycleID
		LEFT JOIN OrgFieldsValues OrgField1 ON PH.OrgField1ID = OrgField1.OrgFieldID
		LEFT JOIN OrgFieldsValues OrgField2 ON PH.OrgField2ID = OrgField2.OrgFieldID
		LEFT JOIN OrgFieldsValues OrgField3 ON PH.OrgField3ID = OrgField3.OrgFieldID
		LEFT JOIN OrgFieldsValues OrgField4 ON PH.OrgField4ID = OrgField4.OrgFieldID
		LEFT JOIN OrgFieldsValues OrgField5 ON PH.OrgField5ID = OrgField5.OrgFieldID
		LEFT JOIN OrgFieldsValues OrgField6 ON PH.OrgField6ID = OrgField6.OrgFieldID
		LEFT JOIN OrgFieldsValues OrgField7 ON PH.OrgField7ID = OrgField7.OrgFieldID
		LEFT JOIN OrgFieldsValues OrgField8 ON PH.OrgField8ID = OrgField8.OrgFieldID
		LEFT JOIN OrgFieldsValues OrgField9 ON PH.OrgField9ID = OrgField9.OrgFieldID
		INNER JOIN Classes ON Classes.eeClassID = PH.eeClassID  AND Classes.EmployersID = PH.EmployersID
		LEFT JOIN Classes PreviousClass ON PreviousClass.eeClassID = PH.PreviouseeClassID  AND PreviousClass.EmployersID = PH.EmployersID
		LEFT JOIN (eeDynamicTableListValue DTLE INNER JOIN eeDynamicColumns eDC1 ON eDC1.eeDynamicColumnsID = DTLE.eeDynamicColumnsID AND eDC1.eeDynamicColumnsID = 125) ON DTLE.ListID = PH.EthnicCode
		LEFT JOIN (eeDynamicTableListValue DTLC INNER JOIN eeDynamicColumns eDC2 ON eDC2.eeDynamicColumnsID = DTLC.eeDynamicColumnsID AND eDC2.eeDynamicColumnsID = 126) ON DTLC.ListID = PH.CitizenshipStatus
		LEFT JOIN (eeDynamicTableListValue DTLH INNER JOIN eeDynamicColumns eDC3 ON eDC3.eeDynamicColumnsID = DTLH.eeDynamicColumnsID AND eDC3.eeDynamicColumnsID = 127) ON DTLH.ListID = PH.HealthRelatedCode
WHERE
		PH.PersonsID = @PersonsID
		--AND PH.LogonID IS NOT NULL -- jchospail 5/15/2002 --Removed 2/12/2004 scudd

ORDER BY  	PH.HistoryDataChangeDate Desc, PH.UpdateNumber desc    -- kbeke 09/30/2003 Correct ordering for all history tables is HistoryDataChangeDate Desc, UpdateNumber desc

Drop Table #PersonTemp

GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
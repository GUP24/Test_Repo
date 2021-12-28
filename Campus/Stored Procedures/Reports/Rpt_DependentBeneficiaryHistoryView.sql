SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



/**************************************************************************************************
FOR:		History of Dependent/Beneficiary
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[3/19/02] 
AUTHOR: 	[Wil Wong]
DESCRIPTION:	History of a Person
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/6/02		JChospail	Remove logic for restricting by administrator as the personsID is unique accross companies.
				Dependent relation should come from custom table
				Removed Cobra Indicator as it is not in the DependentHistory table
4/16/2003	sdarisipudi	Modified for Ver5.0; NEW fields included from DependentsAdditionalInfo table.
9/9/2003	pphillips	Per TTWEB #4368.  Added EmployerID to select logic to prevent picking up 
				erroneous data values.
09/08/2004	yogesh		changed the logon name text to 'System Process' if AuditLogonID in (-5,-9) 
													' Interface Load' if AuditLogonID = -99
													'System Admin' for all other AuditLogonID's
12/3/2009	Subhash		Verificationflag field added to the output 0-'Unverified' 1- verified 2-Rejected QC#10394
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_DependentBeneficiaryHistoryView 
(@PersonsID int, @AdministrationID int)
 
AS

DECLARE @EmployersID int

Set noCount On
Select @EmployersID = EmployersID FROM Persons where PersonsID = @PersonsID

CREATE TABLE #DepTemp (
	[RecordID] [int],
	[DependentsID] [int] ,
	[PersonsID] [int] ,
	[EmployersID] [int] ,
	[DependentOrder] [tinyint] ,
	[IsBeneficiary] [tinyint] ,
	[FirstName] [varchar] (50) ,
	[MiddleName] [varchar] (15) ,
	[LastName] [varchar] (50) ,
	[NameSuffix] [varchar] (50) ,
	[eeGenderID] [int] ,
	[SSN] [char] (11) ,
	[TaxID] [char] (11) ,
	[DateOfBirth] [smalldatetime] ,
	[eeMaritalStatusID] [int] ,
	[Title] [varchar] (15) ,
	[Email] [varchar] (50) ,
	[SameAddressAsPerson] [tinyint] ,
	[Address] [varchar] (50) ,
	[Address2] [varchar] (50) ,
	[City] [varchar] (40) ,
	[State] [char] (2) ,
	[Zip] [varchar] (10) ,
	[County] [varchar] (50) ,
	[Country] [varchar] (50) ,
	[HideUnhideFlag] [tinyint] ,
	[HomePhone] [varchar] (20) ,
	[WorkPhone] [varchar] (20) ,
	[DeathDate] [smalldatetime],
	[MedicareABeginDate] [smalldatetime] ,
	[MedicareAEndDate] [smalldatetime] ,
	[MedicareBBeginDate] [smalldatetime] ,
	[MedicareBEndDate] [smalldatetime] ,
	[MedicareNumber] [varchar] (18) ,
	[MedicareReason] [varchar] (255) ,
	[eeDependentRelationID] [int] ,
	[eeDependentStatusID] [int] ,
	[eeSalutationID] [int] ,
	[EmployerKey] [varchar] (30) ,
	[AuditLogonID] [int] ,
	[HistoryDataChangeDate] [smalldatetime] ,
	[BirthState] [char] (2) ,
	[GrossAnnualPay] [decimal](18, 2) ,
	[HoursWorkedPerWeek] [decimal](18, 2) ,
	[JobTitle] [varchar] (20) ,
	[HireDate] [smalldatetime],
	[EmpName] [varchar] (50) ,
	[EmpAddress] [varchar] (50) ,
	[EmpAddress1] [varchar] (50) ,
	[EmpCity] [varchar] (40) ,
	[EmpState] [char] (2) ,
	[EmpZip] [varchar] (10) ,
	[EmpPhone] [varchar] (12) ,
	[EmpFTID] [varchar] (50) ,
	[CurrentlyWorking] [tinyint] ,
	[OccupationCode] [varchar] (50) ,
	[NamePrefix] [varchar] (20) ,
	[HealthRelatedCode] [char] (1) ,
	[Height] [decimal](18, 2) ,
	[Weight] [decimal](18, 2) ,
	[SameMailingAddressFlag] [tinyint] ,
	[MailAddress] [varchar] (50) ,
	[MailAddress1] [varchar] (50) ,
	[MailCity] [varchar] (40) ,
	[MailState] [char] (2) ,
	[MailZip] [varchar] (10) ,
	[MailCounty] [varchar] (50) ,
	[MailCountry] [varchar] (50) ,
	[SchoolName] [varchar] (50) ,
	[SchoolAddress] [varchar] (50) ,
	[SchoolAddress1] [varchar] (50) ,
	[SchoolCity] [varchar] (40) ,
	[SchoolState] [char] (2) ,
	[SchoolZip] [varchar] (10) ,
	[SchoolPhone] [varchar] (12) ,
	[CustodialFlag] [tinyint] ,
	[ResponsiblePersonCode] [varchar] (3) ,
	[CustodialFirstName] [varchar] (50) ,
	[CustodialLastName] [varchar] (50) ,
	[CustodialAddress] [varchar] (50) ,
	[CustodialAddress1] [varchar] (50) ,
	[CustodialCity] [varchar] (40) ,
	[CustodialState] [char] (2) ,
	[CustodialZip] [varchar] (10) ,
	[CustodialPhone] [varchar] (12),
	[VerificationFlag] [tinyint],
	[AddHisdate] [smalldatetime],
	[ColID] [int] ) 
declare @BS  char(2),@GAP decimal(18,2), @HWPW decimal(18,2),@JT  varchar(20) ,@HD  smalldatetime, @EN  varchar(50),
	@EA  varchar(50), @EA1 varchar(50) ,@EC varchar(40) ,@ES char(2) ,@EZ varchar(10) ,@EP varchar(12) ,
	@EFT  varchar(50) ,@CW  tinyint , @OC varchar(50)  ,@NP varchar(20) ,@HRC  char(1),@H  decimal(18,2) ,
	@W decimal(18,2) ,@SMAF tinyint ,@MA varchar(50) ,@MA1 varchar(50) ,@MC varchar(40) ,@MS char(2) ,
	@MZ varchar(10) ,@MCounty varchar(50) ,@MCountry varchar(50) ,@SN varchar(50) ,@SA varchar(50) ,
	@SA1 varchar(50) ,@SC varchar(40), @SS char(2),@SZ varchar(10) ,@SP varchar(12) , @CF tinyint,
	@RPC varchar(3), @CFN varchar(50) ,@CLN varchar(50) ,@CA varchar(50) ,@CA1 varchar(50) ,
	@CC varchar(40) ,@CS char(2),@CZ varchar(10) ,@CP varchar(12), @recID int, @DepID Int,
	@LastHist smalldatetime, @Hist SmallDatetime, @UpNum money, @LastUpNum money, @D int, @AddHisDate smalldatetime,
	@ColID int

Set @RecID = 1
Declare currAllDep cursor for
	Select DependentsID from Dependents where PersonsID = @PersonsID and EmployersID = @EmployersID
Open currAllDep
Fetch Next from currAllDep into @DepID
while @@Fetch_Status = 0
	Begin
	Set @ColID = 0
	Declare currdep1 cursor for 
		Select DependentsID, Updatenumber, HistoryDataChangedate from DependentsHistory where DependentsID = @DepID and EmployersID = @EmployersID
		Order by HistoryDataChangedate Asc
	Open currdep1
	Fetch Next from currdep1 into @D, @UpNum, @Hist
	while @@Fetch_Status = 0
		Begin
		Insert Into #DepTemp ([RecordID] ,[DependentsID] ,[PersonsID] ,[EmployersID] ,[DependentOrder] ,[IsBeneficiary] ,
		[FirstName] ,[MiddleName] ,[LastName] ,[NameSuffix] ,[eeGenderID] ,[SSN] ,[TaxID] ,[DateOfBirth] ,[eeMaritalStatusID] ,
		[Title] ,[Email] ,[SameAddressAsPerson] ,[Address] ,[Address2] ,[City] ,[State] ,[Zip] ,[County] ,[Country] ,
		[HideUnhideFlag] ,[HomePhone] ,[WorkPhone] ,[DeathDate] ,[MedicareABeginDate] ,[MedicareAEndDate] ,[MedicareBBeginDate] ,
		[MedicareBEndDate] ,[MedicareNumber] ,[MedicareReason] ,[eeDependentRelationID] ,[eeDependentStatusID] ,[eeSalutationID] ,
		[EmployerKey] ,	[VerificationFlag], [AuditLogonID] ,[HistoryDataChangeDate], [ColID] )
		Select @RecID ,[DependentsID] ,[PersonsID] ,[EmployersID] ,[DependentOrder] ,[IsBeneficiary] ,
		[FirstName] ,[MiddleName] ,[LastName] ,[NameSuffix] ,[eeGenderID] ,[SSN] ,[TaxID] ,[DateOfBirth] ,[eeMaritalStatusID] ,
		[Title] ,[Email] ,[SameAddressAsPerson] ,[Address] ,[Address2] ,[City] ,[State] ,[Zip] ,[County] ,[Country] ,
		[HideUnhideFlag] ,[HomePhone] ,[WorkPhone] ,[DeathDate] ,[MedicareABeginDate] ,[MedicareAEndDate] ,[MedicareBBeginDate] ,
		[MedicareBEndDate] ,[MedicareNumber] ,[MedicareReason] ,[eeDependentRelationID] ,[eeDependentStatusID] ,[eeSalutationID] ,
		[EmployerKey] ,	[VerificationFlag], [AuditLogonID] ,[HistoryDataChangeDate] , @ColID from DependentsHistory
		Where DependentsID = @D  and UpdateNumber = @UpNum and datediff(mi, @Hist , HistoryDataChangeDate) = 0

		Select 	Top 1 @BS = [BirthState] ,@GAP = [GrossAnnualPay] ,@HWPW = [HoursWorkedPerWeek] ,@JT = [JobTitle] ,@HD = [HireDate] ,
		@EN = [EmpName] ,@EA = [EmpAddress] ,@EA1 = [EmpAddress1] ,@EC = [EmpCity] ,@ES = [EmpState] ,@EZ = [EmpZip] ,@EP = [EmpPhone] ,
		@EFT = [EmpFTID] ,@CW = [CurrentlyWorking] ,@OC = [OccupationCode] ,@NP = [NamePrefix] ,@HRC = [HealthRelatedCode] ,@H =  [Height] ,
		@W = [Weight] ,	@SMAF = [SameMailingAddressFlag] ,@MA = [MailAddress] ,	@MA1 = [MailAddress1],	@MC = [MailCity] ,@MS= [MailState],
		@MZ= [MailZip] ,@MCounty= [MailCounty] ,@MCountry= [MailCountry] ,@SN =[SchoolName] ,@SA =[SchoolAddress] ,@SA1= [SchoolAddress1] ,
		@SC =[SchoolCity] ,@SS =[SchoolState] ,@SZ =[SchoolZip] ,@SP =[SchoolPhone] ,@CF =[CustodialFlag] ,@RPC= [ResponsiblePersonCode] ,
		@CFN =[CustodialFirstName] ,@CLN =[CustodialLastName] ,@CA =[CustodialAddress] ,@CA1 =[CustodialAddress1] ,@cC =[CustodialCity] ,
		@CS =[CustodialState] ,@CZ =[CustodialZip] ,@CP =[CustodialPhone]  from DependentsAdditionalInfoHistory
		Where 	DependentsID = @D  and datediff(mi, HistoryDataChangeDate, @Hist ) > 0
		Order By HistoryDataChangeDate Desc

		Update #DepTemp
		Set [BirthState] = @BS  ,[GrossAnnualPay] = @GAP ,[HoursWorkedPerWeek] = @HWPW ,[JobTitle] = @JT  ,[HireDate] = @HD  ,
		[EmpName] = @EN  ,[EmpAddress] = @EA  ,[EmpAddress1] = @EA1  ,[EmpCity] = @EC  ,[EmpState] = @ES  ,[EmpZip] =@EZ  ,
		[EmpPhone]= @EP  ,[EmpFTID] =@EFT  ,[CurrentlyWorking]= @CW  ,[OccupationCode] =@OC  ,[NamePrefix] =@NP  ,
		[HealthRelatedCode]= @HRC  ,[Height] =@H   ,[Weight] =@W  ,[SameMailingAddressFlag]= @SMAF  ,[MailAddress] =@MA  ,
		[MailAddress1] =@MA1  ,	[MailCity] =@MC  ,[MailState] =@MS ,[MailZip] =@MZ ,[MailCounty] =@MCounty ,
		[MailCountry] =@MCountry ,[SchoolName]= @SN ,[SchoolAddress] =@SA ,[SchoolAddress1] =@SA1 ,[SchoolCity] =@SC ,
		[SchoolState] =@SS ,[SchoolZip] =@SZ ,[SchoolPhone]= @SP ,[CustodialFlag]= @CF ,[ResponsiblePersonCode] =@RPC ,
		[CustodialFirstName] =@CFN ,[CustodialLastName] =@CLN ,	[CustodialAddress] =@CA ,[CustodialAddress1] =@CA1 ,
		[CustodialCity] =@CC ,[CustodialState] =@CS ,[CustodialZip] =@CZ ,[CustodialPhone] = @CP 
		Where RecordID = @RecID

		--Select @D, @UpNum, @Hist
		Set @recID = @RecID +1 
		Set @LastUpNum = @UpNum
		Set @LastHist = @Hist
		Set @ColID = @ColID + 1
		Fetch Next from currdep1 into @D, @UpNum, @Hist
		End
	Close currdep1
	Deallocate currdep1
	If (Select count(*) from DependentsAdditionalInfoHistory Where DependentsID = @DepID  
		and datediff(mi, @LastHist, HistoryDataChangeDate ) >= 0) > 0
		Begin
		Insert Into #DepTemp ([RecordID] ,[DependentsID] ,[PersonsID] ,[EmployersID] ,[DependentOrder] ,[IsBeneficiary] ,
		[FirstName] ,[MiddleName] ,[LastName] ,[NameSuffix] ,[eeGenderID] ,[SSN] ,[TaxID] ,[DateOfBirth] ,[eeMaritalStatusID] ,
		[Title] ,[Email] ,[SameAddressAsPerson] ,[Address] ,[Address2] ,[City] ,[State] ,[Zip] ,[County] ,[Country] ,
		[HideUnhideFlag] ,[HomePhone] ,[WorkPhone] ,[DeathDate] ,[MedicareABeginDate] ,[MedicareAEndDate] ,[MedicareBBeginDate] ,
		[MedicareBEndDate] ,[MedicareNumber] ,[MedicareReason] ,[eeDependentRelationID] ,[eeDependentStatusID] ,[eeSalutationID] ,
		[EmployerKey] ,	[VerificationFlag], [AuditLogonID] ,[HistoryDataChangeDate],[ColID] )
		Select @RecID ,[DependentsID] ,[PersonsID] ,[EmployersID] ,[DependentOrder] ,[IsBeneficiary] ,
		[FirstName] ,[MiddleName] ,[LastName] ,[NameSuffix] ,[eeGenderID] ,[SSN] ,[TaxID] ,[DateOfBirth] ,[eeMaritalStatusID] ,
		[Title] ,[Email] ,[SameAddressAsPerson] ,[Address] ,[Address2] ,[City] ,[State] ,[Zip] ,[County] ,[Country] ,
		[HideUnhideFlag] ,[HomePhone] ,[WorkPhone] ,[DeathDate] ,[MedicareABeginDate] ,[MedicareAEndDate] ,[MedicareBBeginDate] ,
		[MedicareBEndDate] ,[MedicareNumber] ,[MedicareReason] ,[eeDependentRelationID] ,[eeDependentStatusID] ,[eeSalutationID] ,
		[EmployerKey] ,[VerificationFlag],	[AuditLogonID] ,[HistoryDataChangeDate], @ColID from DependentsHistory
		Where DependentsID = @DepID  and UpdateNumber = @LastUpNum and datediff(mi, @LastHist , HistoryDataChangeDate) = 0

		Select 	Top 1 @BS = [BirthState] ,@GAP = [GrossAnnualPay] ,@HWPW = [HoursWorkedPerWeek] ,@JT = [JobTitle] ,@HD = [HireDate] ,
		@EN = [EmpName] ,@EA = [EmpAddress] ,@EA1 = [EmpAddress1] ,@EC = [EmpCity] ,@ES = [EmpState] ,@EZ = [EmpZip] ,@EP = [EmpPhone] ,
		@EFT = [EmpFTID] ,@CW = [CurrentlyWorking] ,@OC = [OccupationCode] ,@NP = [NamePrefix] ,@HRC = [HealthRelatedCode] ,@H =  [Height] ,
		@W = [Weight] ,	@SMAF = [SameMailingAddressFlag] ,@MA = [MailAddress] ,	@MA1 = [MailAddress1],	@MC = [MailCity] ,@MS= [MailState],
		@MZ= [MailZip] ,@MCounty= [MailCounty] ,@MCountry= [MailCountry] ,@SN =[SchoolName] ,@SA =[SchoolAddress] ,@SA1= [SchoolAddress1] ,
		@SC =[SchoolCity] ,@SS =[SchoolState] ,@SZ =[SchoolZip] ,@SP =[SchoolPhone] ,@CF =[CustodialFlag] ,@RPC= [ResponsiblePersonCode] ,
		@CFN =[CustodialFirstName] ,@CLN =[CustodialLastName] ,@CA =[CustodialAddress] ,@CA1 =[CustodialAddress1] ,@cC =[CustodialCity] ,
		@CS =[CustodialState] ,@CZ =[CustodialZip] ,@CP =[CustodialPhone] , @AddHisdate =  [HistoryDataChangeDate]
		from DependentsAdditionalInfoHistory
		Where 	DependentsID = @DepID  and datediff(mi, @LastHist, HistoryDataChangeDate ) > = 0
		Order By HistoryDataChangeDate Desc

		Update #DepTemp
		Set [BirthState] = @BS  ,[GrossAnnualPay] = @GAP ,[HoursWorkedPerWeek] = @HWPW ,[JobTitle] = @JT  ,[HireDate] = @HD  ,
		[EmpName] = @EN  ,[EmpAddress] = @EA  ,[EmpAddress1] = @EA1  ,[EmpCity] = @EC  ,[EmpState] = @ES  ,[EmpZip] =@EZ  ,
		[EmpPhone]= @EP  ,[EmpFTID] =@EFT  ,[CurrentlyWorking]= @CW  ,[OccupationCode] =@OC  ,[NamePrefix] =@NP  ,
		[HealthRelatedCode]= @HRC  ,[Height] =@H   ,[Weight] =@W  ,[SameMailingAddressFlag]= @SMAF  ,[MailAddress] =@MA  ,
		[MailAddress1] =@MA1  ,	[MailCity] =@MC  ,[MailState] =@MS ,[MailZip] =@MZ ,[MailCounty] =@MCounty ,
		[MailCountry] =@MCountry ,[SchoolName]= @SN ,[SchoolAddress] =@SA ,[SchoolAddress1] =@SA1 ,[SchoolCity] =@SC ,
		[SchoolState] =@SS ,[SchoolZip] =@SZ ,[SchoolPhone]= @SP ,[CustodialFlag]= @CF ,[ResponsiblePersonCode] =@RPC ,
		[CustodialFirstName] =@CFN ,[CustodialLastName] =@CLN ,	[CustodialAddress] =@CA ,[CustodialAddress1] =@CA1 ,
		[CustodialCity] =@CC ,[CustodialState] =@CS ,[CustodialZip] =@CZ ,[CustodialPhone] = @CP ,[HistoryDataChangeDate] = @AddHisDate
		Where RecordID = @RecID

		Set @RecID = @RecID + 1 
		End
	Fetch Next from currAllDep into @DepID
	End
Close currAllDep
Deallocate currAllDep


SELECT 	DISTINCT DH.LastName,
		DH.FirstName,
		DH.MiddleName,
		DH.NameSuffix,
		DH.DependentOrder,
		CASE DH.IsBeneficiary WHEN 1 THEN 'Beneficiary' 
		      WHEN 2 THEN 'Dependent' 
		      WHEN 3 THEN 'Both' 
		      WHEN 4 THEN 'None' 
		END AS 'Dependent/Beneficiary',
		EmployerDependentRelation.RelationShipName AS Relationship, -- 8/6/02
		CASE DH.eeGenderID WHEN 2 THEN 'Female' ELSE 'Male' END AS Gender,
		MS.MaritalStatusName,
		DH.DateOfBirth AS BirthDate,
		DH.Title,
		DH.SSN,
		DH.TaxID,
		CASE DH.SameAddressAsPerson WHEN 0 THEN 'No' ELSE 'Yes' END AS 'SameAddAsEmp',
		DH.Address AS Street,
		DH.Address2 AS Street2,	
		DH.City,
		DH.State,
		DH.Zip AS ZipCode,
		DH.County,
		DH.Country,
		DH.HomePhone,
		DH.WorkPhone,
		DH.Email AS EmailAddress,
		eeDependentStatus.DependentStatusName AS Status,
		DH.DeathDate,
		CASE DH.HideUnhideFlag WHEN 0 THEN 'Not Hidden' ELSE 'Hidden' END AS [Hidden Status],
		DH.MedicareABeginDate,
		DH.MedicareAEndDate,
		DH.MedicareBBeginDate,
		DH.MedicareBEndDate,
		DH.MedicareNumber,
		DH.MedicareReason,
		DH.BirthState,
		DH.CurrentlyWorking,
		DH.CustodialAddress,
		DH.CustodialAddress1,
		DH.CustodialCity,
		DH.CustodialFirstName,
		DH.CustodialFlag,
		DH.CustodialLastName,
		DH.CustodialPhone,
		DH.CustodialState,
		DH.CustodialZip,
		DH.EmpAddress,
		DH.EmpAddress1,
		DH.EmpCity,
		DH.EmpFTID,
		DH.EmpName,
		DH.EmpPhone,
		DH.EmpState,
		DH.EmpZip,
		DH.GrossAnnualPay,
		DH.HistoryDataChangeDate,
		(SELECT 
		CASE 	WHEN (SELECT Persons.PersonsID FROM Persons WHERE Persons.LogonID = DH.AuditLogonID) IS NOT NULL THEN
		(SELECT CASE WHEN Persons.MiddleName IS NULL THEN Persons.LastName + ', ' + Persons.FirstName ELSE Persons.LastName + ', ' + Persons.FirstName + ' ' + Persons.MiddleName END FROM Persons WHERE Persons.LogonID = DH.AuditLogonID)
		ELSE
		CASE 	WHEN (SELECT Administration.AdministrationID FROM Administration WHERE Administration.LogonID = DH.AuditLogonID) IS NOT NULL THEN
			(SELECT CASE WHEN Administration.MiddleName IS NULL THEN Administration.LastName + ', ' + Administration.FirstName ELSE Administration.LastName + ', ' + Administration.FirstName + ' ' + Administration.MiddleName END FROM Administration WHERE Administration.LogonID = DH.AuditLogonID) 
			When ( DH.AuditLogonID in (-5,-9)) then 'System Process'
			When (DH.AuditLogonID  = -99) then 'Inbound interface feed'
			When (DH.AuditLogonID < 0 and DH.AuditLogonID not in (-5,-9,-99)) then 'System Admin'
			Else 'Unknown'
			END
		END) AS ChangedBy, 
		DH.EmployerKey,
		DH.HealthRelatedCode,
		DH.Height,
		DH.Weight,
		DH.HireDate,
		DH.HoursWorkedPerWeek AS HWPW,
		DH.JobTitle,
		DH.MailAddress,
		DH.MailAddress1,
		DH.MailCity,
		DH.MailCountry,
		DH.MailCounty,
		DH.MailState,
		DH.MailZip,
		DH.NamePrefix,
		DH.OccupationCode,
		DH.ResponsiblePersonCode AS RPCode,
		DH.SameMailingAddressFlag AS SMAF,
		DH.SchoolAddress,
		DH.SchoolAddress1,
		DH.SchoolCity,
		DH.SchoolName,
		DH.SchoolPhone,
		DH.SchoolState,
		DH.SchoolZip,
		CASE DH.VerificationFlag WHEN 0 THEN 'Unverified' 
		      WHEN 1 THEN 'Verified' 
		      WHEN 2 THEN 'Rejected' 
		END AS 'VerificationFlag',
		DH.DependentsID,
		DH.ColID

FROM 		Persons
		INNER JOIN #Deptemp DH ON Persons.PersonsID = DH.PersonsID
		INNER JOIN eeMaritalStatus MS ON MS.eeMaritalStatusID = DH.eeMaritalStatusID 
		INNER JOIN EmployerDependentRelation ON EmployerDependentRelation.eeDependentRelationID = DH.eeDependentRelationID -- 8/6/02
			AND EmployerDependentRelation.EmployersID = Persons.EmployersID
		INNER JOIN eeDependentStatus ON eeDependentStatus.eeDependentStatusID = DH.eeDependentStatusID
WHERE 		Persons.PersonsID = @PersonsID and Persons.EmployersId = @EmployersID
ORDER BY 	DH.DependentsID asc, DH.ColID Desc --   DH.HistoryDataChangeDate DESC --jchospail 5/14/2002


Drop Table #DepTemp



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

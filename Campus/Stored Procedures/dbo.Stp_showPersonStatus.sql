
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_showPersonStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_showPersonStatus]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE PROCEDURE dbo.Stp_showPersonStatus 
(
@PersonID int , @EmployersID int, @PersonFlag int, @TableID int
)

AS
--=========== Verified For Campus 4.5 -- PK ====================================
/********************************************************************************
FOR:		showPersonStatus
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
				Modified for the new table structure
06/07/2002	Subhash		New Salary (Salary4Value, 5, 6 & 7) fields added
06/25/2002	Subhash		New Columns in Persons table included
02/07/2003	Subhash		New table PersonAdditionalInfo data is queried for Campus5.0
08/11/2008	Subhash		New Field EmployeeID added QC# 9001
********************************************************************************/

-- For @PersonFlag: 0 - Person, 1 - SuperAdmin, 2 - Admin, 3 - ReadOnly, 4 - Agent

Declare @PersonsID  int
Declare @EmployersLocationID  int
Declare @eeSalutationID  int
Declare @FirstName  varchar(50)
Declare @MiddleName  varchar(15)
Declare @LastName  varchar(50)
Declare @eeGenderID  int
Declare @SSN  varchar(11)
Declare @TaxID  varchar(11)
Declare @DateOfBirth  smalldatetime
Declare @eeMaritalStatusID  int
Declare @Title  varchar(50)
Declare @Address  varchar(50)
Declare @Address2  varchar(50)
Declare @City  varchar(40)
Declare @State  varchar(2)
Declare @Zip  varchar(10)
Declare @HomePhone varchar(20)  
Declare @WorkPhone  varchar(20)
Declare @CellularPhone  varchar(20)
Declare @Fax  varchar(20)
Declare @Email  varchar(50)
Declare @eeClassID  int
Declare @eePersonStatusID  int
Declare @PayCycleID  int
Declare @HireDate  smalldatetime
Declare @AdjustedHireDate  smalldatetime
Declare @TerminationDate  smalldatetime
Declare @LastTerminationDate  smalldatetime
Declare @RetirementDate  smalldatetime
Declare @LeaveofAbsenceDate  smalldatetime
Declare @DeathDate  smalldatetime
Declare @ClassDate  smalldatetime
Declare @UserName  varchar(50)
Declare @OrgField1ID  int
Declare @OrgField2ID int
Declare @OrgField3ID  int
Declare @OrgField4ID  int
Declare @OrgField5ID  int
Declare @OrgField6ID  int
Declare @OrgField7ID  int
Declare @OrgField8ID  int
Declare @OrgField9ID  int
Declare @Salary1Value  money
Declare @Salary2Value  money
Declare @Salary3Value  money
Declare @Salary4Value  money
Declare @Salary5Value  money
Declare @Salary6Value  money
Declare @Salary7Value  money
Declare @OrgDate1  smalldatetime
Declare @OrgDate2  smalldatetime
Declare @OrgDate3  smalldatetime
Declare @OrgDate4  smalldatetime
Declare @OrgDate5  smalldatetime
Declare @COBRAFlag  int
Declare @EmployersLocationName  varchar(100)
Declare @Description  varchar(100)
Declare @MaritalStatusName  varchar(100)
Declare @SalutationDescription  varchar(100)
Declare @GenderName  varchar(100)
Declare @ClassName varchar(100)
Declare @NbOfPayChecks int
Declare @InfoField1 varchar(200)
Declare @InfoField2 varchar(200) 
Declare @InfoField3 varchar(200) 
Declare @InfoField4 varchar(200)
Declare @InfoField5 varchar(200)
Declare @InfoField6 varchar(200)
Declare @InfoField7 varchar(200) 
Declare @InfoField8 varchar(200) 
Declare @IVRPin varchar(8)
Declare @HandicapStatus int 
Declare @HCEFlag int 
Declare @SSNFlag int 
Declare @OverrideEligibilityFlag int
Declare @County varchar(50) 
Declare @Country varchar(50) 
Declare @OverrideZip varchar(10) 
Declare @OverrideState varchar(2) 
Declare @LOAReason varchar(64) 
Declare @TerminationReason varchar(64)
Declare @MedicareReason varchar(255) 
Declare @MedicareNumber varchar(18)
Declare @LeaveOfAbsenceReturnDate smalldatetime 
Declare @AddressChangeDate smalldatetime 
Declare @MedicareABeginDate smalldatetime 
Declare @MedicareBBeginDate smalldatetime 
Declare @MedicareAEndDate smalldatetime 
Declare @MedicareBEndDate smalldatetime
Declare @LTDDate smalldatetime
Declare @LTDReturnDate smalldatetime
Declare @LocationChangeDate smalldatetime
Declare @EmployerKey varchar(30) 
Declare @PayCycleName varchar(100)
Declare @EmployeeID varchar(50)
-- According to the modified table structure - Subhash, 6/25/02
Declare @NameSuffix varchar(5), @BirthState varchar(2), @Department varchar(50), @OccupationCode varchar(50), 
	@HoursWorkedPerWeek float(8), @PayCheckFreq int

Declare @Caption varchar(1000)  
Declare @TableName varchar(50)
Declare @Name varchar(50)
Declare @NameProperty varchar(50)  
Declare @IDProperty  varchar(50)
Declare @ColumnOrder int
Declare @OrgFieldValue varchar(50)
Declare @value varchar(200)
Declare @CheckValue varchar(100)
Declare @ListTableName Varchar(100)
Declare @eeFieldTypeID int
Declare @NeedEmployerID int
Declare @MaximumLength int
Declare @HaveList int
Declare @Required int
Declare @EditFlag int

Declare @EthnicCode int, @CitizenshipStatus int, @HealthRelatedCode int, @Height decimal(18,2), @Weight decimal(18,2), @SameMailingAddressFlag int,
	@MailingAddress varchar(100), @MailingAddress1 varchar(100), @MailingCity varchar(100), @MailingState varchar(100), 
	@MailingZip varchar(100), @MailingCounty varchar(50), @MailingCountry varchar(50)

-- According to the modified table structure - Subhash, 6/7/02
Declare @ForViewableFlag int, @ForUpdateableFlag int, @ForInsertableFlag int, @UserTypeFlag int, @ValidatedByASP int

set nocount on
if @TableID = 1
	Begin
	SELECT @PersonsID=Persons.PersonsID, @EmployersLocationID=Persons.EmployersLocationID, @eeSalutationID=Persons.eeSalutationID, 
	@FirstName=Persons.FirstName, @MiddleName=Persons.MiddleName, @LastName=Persons.LastName, @NameSuffix = Persons.NameSuffix, @eeGenderID=Persons.eeGenderID, 
	@SSN=Persons.SSN, @TaxID=Persons.TaxID, @DateOfBirth=Persons.DateOfBirth, @BirthState = Persons.BirthState, @eeMaritalStatusID=Persons.eeMaritalStatusID, 
	@Title=Persons.Title, @Department = Persons.Department, @Address=Persons.Address, @Address2=Persons.Address2, @City=Persons.City, @State=Persons.State, 
	@Zip=Persons.Zip, @HomePhone=Persons.HomePhone, @WorkPhone=Persons.WorkPhone, @CellularPhone=Persons.CellularPhone, @Fax=Persons.Fax, @Email=Persons.Email, 
	@OccupationCode = Persons.OccupationCode, @eeClassID=Persons.eeClassID, @eePersonStatusID=Persons.eePersonStatusID, @PayCycleID=Persons.PayCycleID, 
	@HoursWorkedPerWeek = Persons.HoursWorkedPerWeek, @PayCheckFreq = Persons.PayCheckFreq, @HireDate=Persons.HireDate, @AdjustedHireDate=Persons.AdjustedHireDate, 
	@TerminationDate=Persons.TerminationDate, @LastTerminationDate=Persons.LastTerminationDate, @RetirementDate=Persons.RetirementDate, 
	@LeaveofAbsenceDate=Persons.LeaveofAbsenceDate, @Deathdate=Persons.DeathDate, @ClassDate=Persons.ClassDate, @UserName=Persons.UserName, @OrgField1ID=POV.OrgField1ID, 
	@OrgField2ID=POV.OrgField2ID, @OrgField3ID=POV.OrgField3ID, @OrgField4ID=POV.OrgField4ID, @OrgField5ID=POV.OrgField5ID, 
	@OrgField6ID=POV.OrgField6ID, @OrgField7ID=POV.OrgField7ID, @OrgField8ID=POV.OrgField8ID, @OrgField9ID=POV.OrgField9ID, 
	@Salary1Value=PSV.Salary1Value, @Salary2Value=PSV.Salary2Value, @Salary3Value=PSV.Salary3Value, @Salary4Value=PSV.Salary4Value, 
	@Salary5Value=PSV.Salary5Value, @Salary6Value=PSV.Salary6Value, @Salary7Value=PSV.Salary7Value, 
	@OrgDate1=POD.OrgDate1, @OrgDate2=POD.OrgDate2, @OrgDate3=POD.OrgDate3, @OrgDate4=POD.OrgDate4, @OrgDate5=POD.OrgDate5, 
	@EmployersLocationName=EmployersLocation.Name, @Description=EmployerPersonStatus.PersonStatusName, @MaritalStatusName=eeMaritalStatus.MaritalStatusName, 
	@SalutationDescription=eeSalutation.Description , @GenderName=eeGender.GenderName, @PayCycleName = rtrim(ltrim(PayCycle.PayCycleName + ' - ' + cast(PayCycle.NbOfPayChecks as varchar(100)))),
	@ClassName=Classes.ClassName, @NbOfPayChecks=PayCycle.NbOfPayChecks , @InfoField1 = PIV.InfoField1 , @EmployerKey = Persons.EmployerKey,
	@InfoField2 = PIV.InfoField2 , @InfoField3 = PIV.InfoField3 , @InfoField4 = PIV.InfoField4 , @InfoField5 = PIV.InfoField5 , 
	@InfoField6 = PIV.InfoField6 , @InfoField7 = PIV.InfoField7 , @InfoField8 = PIV.InfoField8 , @IVRPin = Persons.IVRPin ,
	@HandicapStatus = Persons.HandicapStatus , @HCEFlag = Persons.HCEFlag , @SSNFlag = Persons.SSNFlag , @OverrideEligibilityFlag = Persons.OverrideEligibilityFlag ,
	@County = Persons.County , @Country = Persons.Country , @OverrideZip = Persons.OverrideZip , @OverrideState = Persons.OverrideState , 
	@LOAReason = Persons.LeaveOfAbsenceReason , @TerminationReason = Persons.TerminationReason , @MedicareReason = Persons.MedicareReason , 
	@MedicareNumber = Persons.MedicareNumber , @LeaveOfAbsenceReturnDate = Persons.LeaveOfAbsenceReturnDate , @AddressChangeDate = Persons.AddressChangeDate , 
	@MedicareABeginDate = Persons.MedicareABeginDate , @MedicareBBeginDate = Persons.MedicareBBeginDate , @MedicareAEndDate = Persons.MedicareAEndDate , 
	@MedicareBEndDate = Persons.MedicareBEndDate, @LTDDate = Persons.LTDDate, @LTDReturnDate = Persons.LTDReturnDate, @LocationChangeDate = Persons.LocationChangeDate,  
	@EthnicCode = PAI.EthnicCode, @CitizenshipStatus = PAI.CitizenshipStatus, @HealthRelatedCode = PAI.HealthRelatedCode, @Height = PAI.Height, @Weight = PAI.Weight, 
	@SameMailingAddressFlag = PAI.SameMailingAddressFlag, @MailingAddress = PAI.MailingAddress, @MailingAddress1 = PAI.MailingAddress1, @MailingCity = PAI.MailingCity, 
	@MailingState = PAI.MailingState, @MailingZip = PAI.MailingZip, @MailingCounty = PAI.MailingCounty, @MailingCountry = PAI.MailingCountry , @EmployeeID = Persons.EmployeeID
	FROM Persons 
	INNER JOIN EmployersLocation ON  Persons.EmployersLocationID = EmployersLocation.EmployersLocationID
	INNER JOIN Employers ON EmployersLocation.EmployersID = Employers.EmployersID
	Left Outer JOIN PersonOrgValue POV ON Persons.PersonsID = POV.PersonsID
	Left Outer  JOIN PersonSalaryValue PSV ON Persons.PersonsID = PSV.PersonsID
	Left Outer JOIN PersonOrgDateValue POD ON Persons.PersonsID = POD.PersonsID
	Left Outer JOIN PersonInfoValue PIV ON Persons.PersonsID = PIV.PersonsID 
	Left Outer JOIN PersonAdditionalInfo PAI ON Persons.PersonsID = PAI.PersonsID AND Persons.EmployersID = PAI.EmployersID 
	INNER JOIN eeSalutation ON Persons.eeSalutationID = eeSalutation.eeSalutationID 
	INNER JOIN eeGender ON Persons.eeGenderID = eeGender.eeGenderID 
	INNER JOIN eeMaritalStatus ON Persons.eeMaritalStatusID = eeMaritalStatus.eeMaritalStatusID 
	INNER JOIN EmployerPersonStatus ON Persons.eePersonStatusID = EmployerPersonStatus.eePersonStatusID and Persons.EmployersID = EmployerPersonStatus.EmployersID
	INNER JOIN Classes ON Employers.EmployersID = Classes.EmployersID AND Persons.eeClassID = Classes.eeClassID 
	LEFT OUTER JOIN PayCycle ON  Employers.EmployersID = PayCycle.EmployersID AND  Persons.PayCycleID = PayCycle.PayCycleID
	WHERE (Employers.EmployersID = @EmployersID) AND  (Persons.PersonsID = @PersonID)
	End
else
	Begin
	Select 	@Salary1Value=PSV.Salary1Value, @Salary2Value=PSV.Salary2Value, @Salary3Value=PSV.Salary3Value, @Salary4Value=PSV.Salary4Value, 
	@Salary5Value=PSV.Salary5Value, @Salary6Value=PSV.Salary6Value, @Salary7Value=PSV.Salary7Value, @NbOfPayChecks=NYPC.NbOfPayChecks,
	@PayCycleName = rtrim(ltrim(NYPC.PayCycleName + ' - ' + cast(NYPC.NbOfPayChecks as varchar(100)))) 
	FROM dbo.NextYearSalaries PSV INNER JOIN dbo.NextYearPayCycle NYPC ON  PSV.PayCycleID = NYPC.PayCycleID
	WHERE (PSV.PersonsID = @PersonID) AND (NYPC.EmployersID = @EmployersID)
	END

create table #tmp1 (CaptionName Varchar(100), CaptionValue varchar(200), IDPropertyName Varchar(100), NamePropertyName Varchar(100), ListTableName Varchar(100), 
			FieldType Int, RequiredFlag Int, EditFlag Int, InsertFlag int, ListFlag Int, EmployersID int, MaximumLength int)

Declare showPerson cursor for
	
	-- Made the select query for the PersonFlag
	SELECT DC.Caption, DC.ColumnOrder, DC.ForViewableFlag, DC.ForUpdateableFlag, DC.ForInsertableFlag, DC.UserTypeFlag, DC.ValidatedByASP, 
		eeDC.ListTableName, eeDC.eeFieldTypeID, eeDC.NeedEmployerID, eeDC.NameProperty, eeDC.IDProperty, eeDC.MaximumLength, eeDC.HaveList
	FROM DynamicColumns DC INNER JOIN eeDynamicColumns eeDC ON DC.eeDynamicColumnsID = eeDC.eeDynamicColumnsID
	WHERE DC.EmployersID = @EmployersID and DC.UserTypeFlag = @PersonFlag and eeDC.eeDynamicTablesID = @TableID
	ORDER By DC.ColumnOrder
open showPerson

Fetch next from  showPerson into @Caption, @ColumnOrder, @ForViewableFlag, @ForUpdateableFlag, @ForInsertableFlag, @UserTypeFlag, @ValidatedByASP,
		@ListTableName, @eeFieldTypeID, @NeedEmployerID, @NameProperty, @IDProperty, @MaximumLength, @HaveList

while @@fetch_status=0
begin
	if @ForViewableFlag = 1
	Begin
		Set @Value = ""
		--select 'as', LTrim(substring(@IDProperty, 9, 1))   
		if LTrim(substring(@IDProperty, 9, 1)) ='1'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField1ID and employersid = @EmployersID
		end
		else if LTrim(substring(@IDProperty, 9, 1)) ='2'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField2ID and employersid = @EmployersID
		end
		else if LTrim(substring(@IDProperty, 9, 1)) ='3'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField3ID and employersid = @EmployersID
		end
		else if LTrim(substring(@IDProperty, 9, 1)) ='4'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField4ID and employersid = @EmployersID
		end
		else if LTrim(substring(@IDProperty, 9, 1)) ='5'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField5ID and employersid = @EmployersID
		end
		else if LTrim(substring(@IDProperty, 9, 1)) ='6'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField6ID and employersid = @EmployersID
		end
		else if LTrim(substring(@IDProperty, 9, 1)) ='7'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField7ID and employersid = @EmployersID
		end
		else if LTrim(substring(@IDProperty, 9, 1)) ='8'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField8ID and employersid = @EmployersID
		end
		else if LTrim(substring(@IDProperty, 9, 1)) ='9'
		Begin
			Select @Value = OrgFieldValue from OrgFieldsValues where OrgFieldID = @OrgField9ID and employersid = @EmployersID
		end
		else if LTrim(@IDProperty)='eeSalutationID'
		Begin
			Set @Value = @SalutationDescription
		end

		else 
		Begin

			if @NameProperty is null
				set @CheckValue = @IDProperty
			else
				set @CheckValue = @NameProperty
			--Select '@CheckValue', @CheckValue
			if ltrim (@CheckValue) = 'OverrideEligibilityFlag'  
			Begin
				Select 	@Value	 = ParameterValue from eeListValue where eeParametersID = 0 and eeListValueID = @OverrideEligibilityFlag
			End
			else if ltrim (@CheckValue) = 'HandicapStatus'  
			Begin
				Select 	@Value	 = ParameterValue from eeListValue where eeParametersID = 0 and eeListValueID = @HandicapStatus
			End
			else if ltrim (@CheckValue) = 'HCEFlag'  									
			Begin
				Select 	@Value	 = ParameterValue from eeListValue where eeParametersID = 0 and eeListValueID = @HCEFlag
			End
			else if  ltrim (@CheckValue) = 'SSNFlag'  
			Begin
				Select 	@Value	 = ParameterValue from eeListValue where eeParametersID = 0 and eeListValueID = @SSNFlag
			End
			else if ltrim (@CheckValue) = 'COBRAFlag'  
			Begin
				Select 	@Value	 = ParameterValue from eeListValue where eeParametersID = 0 and eeListValueID = @COBRAFlag
			End
			else if ltrim (@CheckValue) = 'EthnicCode'  
			Begin
				Select 	@Value	 = ListValue from eeDynamicTableListValue where ListID = @EthnicCode and eeDynamicColumnsID = 125
			End
			else if ltrim (@CheckValue) = 'CitizenshipStatus'  
			Begin
				Select 	@Value	 = ListValue from eeDynamicTableListValue where ListID = @CitizenshipStatus and eeDynamicColumnsID = 126
			End
			else if ltrim (@CheckValue) = 'HealthRelatedCode'  
			Begin
				Select 	@Value	 = ListValue from eeDynamicTableListValue where ListID = @HealthRelatedCode and eeDynamicColumnsID = 127
			End
			else if ltrim (@CheckValue) = 'SameMailingAddressFlag'  
			Begin
				Select 	@Value	 = ParameterValue from eeListValue where eeParametersID = 0 and eeListValueID = @SameMailingAddressFlag
			End
			else
			Begin
		
			Select @Value =  Case  @CheckValue
				When 'FirstName' then  @FirstName 
				When 'MiddleName' then @MiddleName  When 'LastName' then @LastName  When 'NameSuffix' then @NameSuffix
				When 'SSN' then @SSn  When 'TaxID' then @TaxID When 'DateOfBirth' then cast(@DateOfBirth as varchar(11) ) 
				When 'BirthState' then @BirthState  When 'Title' then @Title  When 'Department' then @Department  When 'Address' then @Address 
				When 'Address2' then @Address2  When 'City' then @City  When 'State' then @State  When 'Zip' then @Zip  
				When 'HomePhone' then @HomePhone  When 'WorkPhone' then @WorkPhone  When 'CellularPhone' then @CellularPhone  When 'Fax'  then @Fax
		 		When 'Email' then @Email  When 'OccupationCode' then @OccupationCode  When 'HoursWorkedPerWeek' then cast(@HoursWorkedPerWeek as varchar(20) )  
				When 'PayCheckFreq' then cast(@PayCheckFreq as varchar(20))  When 'HireDate' then cast(@HireDate as varchar(11) )  When 'AdjustedHireDate' then cast(@AdjustedHireDate as varchar(11) )
				When 'TerminationDate' then cast(@TerminationDate as varchar(11) )  When 'LastTerminationDate' then cast(@LastTerminationDate as varchar(11) )
				When 'RetirementDate' then cast(@RetirementDate  as varchar(11) )  When 'LeaveofAbsenceDate' then cast(@LeaveofAbsenceDate  as varchar(11) )
				When 'DeathDate' then cast(@DeathDate as varchar(11) )  When 'ClassDate' then cast(@ClassDate  as varchar(11) )  When 'UserName' then @UserName  
				When 'Salary1Value' then cast(@Salary1Value as varchar(100) )  When 'Salary2Value' then cast(@Salary2Value as varchar(100) ) 
				When 'Salary3Value' then cast(@Salary3Value as varchar(100) )  When 'Salary4Value' then cast(@Salary4Value as varchar(100) ) 
				When 'Salary5Value' then cast(@Salary5Value as varchar(100) )  When 'Salary6Value' then cast(@Salary6Value as varchar(100) ) When 'Salary7Value' then cast(@Salary7Value as varchar(100) )
				When 'OrgDate1' then cast(@OrgDate1 as varchar(11) )  When 'OrgDate2' then cast(@OrgDate2 as varchar(11) )  When 'OrgDate3' then cast(@OrgDate3 as varchar(11) )
				When 'OrgDate4' then cast(@OrgDate4 as varchar(11) )  When 'OrgDate5' then cast(@OrgDate5 as varchar(11) )  
				When 'Name' then @EmployersLocationName  When 'Description' then @Description  When 'MaritalStatusName' then @MaritalStatusName 
				When 'GenderName'  then @GenderName  When 'ClassName' then @ClassName  When 'PayCycleName' then @PayCycleName
				When 'InfoField1' then @InfoField1  When 'InfoField2' then @InfoField2  When 'InfoField3' then @InfoField3  When 'InfoField4' then @InfoField4  
				When 'InfoField5' then @InfoField5  When 'InfoField6' then @InfoField6  When 'InfoField7' then @InfoField7  When 'InfoField8' then @InfoField8 
				When 'IVRPin' then @IVRPin  When 'County' then @County  When 'Country' then @Country  When 'OverrideZip' then @OverrideZip  When 'OverrideState' then @OverrideState 
				When 'LOAReason' then @LOAReason  When 'TerminationReason' then @TerminationReason  When 'MedicareReason' then @MedicareReason  When 'MedicareNumber' then @MedicareNumber 
				When 'LeaveofAbsenceReturnDate' then cast(@LeaveOfAbsenceReturnDate as varchar(11))  When 'AddressChangeDate' then cast(@AddressChangeDate as varchar(11)) 
				When 'MedicareABeginDate' then cast(@MedicareABeginDate as varchar(11))  When 'MedicareBBeginDate' then cast(@MedicareBBeginDate as varchar(11))  
				When 'MedicareAEndDate' then cast(@MedicareAEndDate  as varchar(11))  When 'MedicareBEndDate' then cast(@MedicareBEndDate as varchar(11)) 
				When 'LTDDate'  then cast(@LTDDate as varchar(11))  When 'LTDReturnDate'  then cast(@LTDReturnDate as varchar(11)) 
				When 'LocationChangeDate' then cast(@LocationChangeDate as varchar(11)) When 'EmployerKey'  then @EmployerKey
--				When 'EthnicCode' then cast(@EthnicCode as varchar(10)) When 'CitizenshipStatus' then cast(@CitizenshipStatus as varchar(10)) When 'HealthRelatedCode' then cast(@HealthRelatedCode as varchar(10)) 
				When 'Height' then cast(@Height as varchar(20)) When 'Weight' then cast(@Weight as varchar(20)) --When 'SameMailingAddressFlag' then cast(@SameMailingAddressFlag as varchar(10)) 
				When 'MailingAddress' then @MailingAddress When 'MailingAddress1' then @MailingAddress1 When 'MailingCity' then @MailingCity When 'MailingState' then @MailingState 
				When 'MailingZip' then @MailingZip When 'MailingCounty' then @MailingCounty When 'MailingCountry' then @MailingCountry 
				When 'EmployeeID' then @EmployeeID
				end

			End
							
		End
		Insert into #tmp1 (CaptionName , CaptionValue , IDPropertyName , NamePropertyName , ListTableName , FieldType , RequiredFlag , EditFlag, InsertFlag, ListFlag, EmployersID, MaximumLength )
				values (@Caption, @Value, @IDProperty, @NameProperty, @ListTableName, @eeFieldTypeID, @ValidatedByASP, @ForUpdateableFlag, @ForInsertableFlag, @HaveList, @EmployersID, @MaximumLength)
	end
	Fetch next from  showPerson into @Caption, @ColumnOrder, @ForViewableFlag, @ForUpdateableFlag, @ForInsertableFlag, @UserTypeFlag, @ValidatedByASP,
		@ListTableName, @eeFieldTypeID, @NeedEmployerID, @NameProperty, @IDProperty, @MaximumLength, @HaveList
End

Select * from #tmp1

close showPerson
deallocate showPerson




GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



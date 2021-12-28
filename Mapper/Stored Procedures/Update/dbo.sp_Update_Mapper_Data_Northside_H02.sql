CREATE PROCEDURE stage.sp_Update_Mapper_Data_Northside_H02
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		10/28/2002

History:	Hung Bui		10/28/2002		Created


		Hung Bui		11/18/2002		Modified
		If the Status Code in the file is Termination (1), 
		Death (2), or Retirement ( 3), this interface will not 
		update any Employee Demographic data in Campus except 
		for the person status field and corresponding date 
		field.
		

		Hung Bui		01/27/2003		Modified
		6.2.4.2	If Salary1 is greater than Zero in Campus and Salary1 field 
		in the inbound file is equal to 0, Campus will not be updated. 
		Salary 1 will be updated in Campus by this interfaces at all other 
		cases.
		

		Hung Bui		01/31/2003		Modified
		6.2.5	If the Status Code in the Campus is LOA w/o Benefits (4) and 
				the Status Code in the interface does not match the status 
				code in Campus, this interface will not update the Status 
				code, LOA start date or LOA Return date in Campus.
		6.2.6	If the Status Code in the Campus is “Terminated with Extended 
				Benefits (16) and the Status Code in the interface does not 
				match the status code in Campus, this interface will not 
				update the Status code or termination date in Campus.
		6.2.7	This file will not update Infofield1 or Infofield2.
		

		Hung Bui		02/03/2003		Modified
		6.2.5	If the Status Code in the Campus is LOA w/o Benefits (4) and 
				the Status Code in the interface does not match the status 
				code in Campus, this interface will not update the Status 
				code, LOA start date, LOA Return date, Termination Date, 
				Death Date or Retirement Date in Campus.
		

		Hung Bui		Modified		04/25/2003
		5.0
		

		Thuy Bui		Modified		12/29/2003
		Version 2004.1
		Section 6.2.7 Class Code
		Section 6.2.8 Class Code 2 Retired
		

		Thuy Bui		Modified		01/02/2004
		Section 6.2.8 Class Code 2 Retired
		"If it is class 2 in Campus ..."
		

		Thuy Bui		Modified		03/04/2004
		Modified
		If the Status Code in the file is Termination (1) and Death (2) this 
		interface will not update any Employee Demographic data in Campus except 
		for the person status field and corresponding date field.
		

		Nathan Johnson		Modified		05/19/2004
		Added code to raise a warning if an employee exists in Campus and is either 
		active or termed in the last 2 years, and is NOT on the H01 file. 
		

		Thuy Bui		Modified		05/20/2004
		Modified
		Correct code regarding ClassID. The values using was EmployerKey value, not the system ID value.
		

		Thuy Bui		Modified		06/15/2004
		Modified
		1.1.1 When the Class Code changes from Class 1 Active (1) to Class 3 Ineligible (3), or 3 to 1 the 
		interface should check whether the Retirement Date is populated in the file. If the Retirement Date 
		in the file is not null, then update the Class Date with the Retirement Date, else update the Class Date 
		with the file date.
		

		Thuy Bui		Modified		06/22/2004
		If the Orgfiled4 in the H01 is null, 
		then do nothing (do not update the Orgfield 4 in Campus to null). 
		

		Nathan Johnson		Modified		09/10/2004
		Changed the formatting of the TermDate on the custom Warning (50015).
		Changed to raise a Warning instead of an Error.
		

		Thuy Bui		Modified		01/11/2005
		Set UserName = Campus UserName if Mapper's UserName is null

		Nathan Johnson		Modified		01/27/2005
		Changed @Err_TerminationDate to a varchar so the error report won't have the 
		time (12:00 AM) of the term date on the error report.
		
		Richard W Collins	Modified		02/21/2007
		Added check to "Employee_In_Campus_Not_In_H01" error to look in 
		DataInBAFFEmployees table as well as Persons50 table before declaring 
		an EE as not in the file.
		
		Richard W Collins	Modified		07/23/2008
		Added DP.NET Logging

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Northside_H02 24, 238
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intLogLoadID			int
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

SET @varStoredProc = 'sp_Update_Mapper_Data_Northside_H02'

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID = 	24
	SET @intJobsID = 		238	
*/


-- Status is Termination, Death

SET @varLogMsg = 'Create a temp table to hold PersonsID, PersonStatusID, TerminationDate, DeathDate'
-- Create a temp table to hold PersonsID, PersonStatusID, TerminationDate, DeathDate
create table #tempTable
      (
      PersonsID int, 
      eePersonStatusID int, 
      TerminationDate smalldatetime,
      DeathDate smalldatetime
      )
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

-- Populate temp table with data
SET @varLogMsg = 'Populate temp table with data'

INSERT	INTO #tempTable 

SELECT	CampusPersonsID,
		eePersonStatusID,
		TerminationDate,
		DeathDate
FROM	Persons50
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CampusPersonsID IS NOT NULL			-- Existing records
-- AND		eePersonStatusID IN (1, 2, 3)
AND		eePersonStatusID IN (1, 2)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Update Mapper Persons50 table with data from Campus'
-- Update Mapper Persons50 table with data from Campus
UPDATE	P
SET		[EmployersLocationID]			= CP.[EmployersLocationID]	   ,
		[MapperID]						= CP.[MapperID]				   ,
		[eeSalutationID]				= CP.[eeSalutationID]		   ,
		[FirstName]						= CP.[FirstName]			   ,
		[MiddleName]					= CP.[MiddleName]			   ,
		[LastName]						= CP.[LastName]				   ,
		[NameSuffix]					= CP.[NameSuffix]			   ,
		[eeGenderID]					= CP.[eeGenderID]			   ,
		[SSN]							= CP.[SSN]					   ,
		[TaxID]							= CP.[TaxID]				   ,
		[DateOfBirth]					= CP.[DateOfBirth]			   ,
		[BirthState]					= CP.[BirthState]			   ,
		[eeMaritalStatusID]				= CP.[eeMaritalStatusID]	   ,
		[Title]							= CP.[Title]				   ,
		[Department]					= CP.[Department]			   ,
		[Address]						= CP.[Address]				   ,
		[Address2]						= CP.[Address2]				   ,
		[City]							= CP.[City]					   ,
		[State]							= CP.[State]				   ,
		[Zip]							= CP.[Zip]					   ,
		[County]						= CP.[County]				   ,
		[Country]						= CP.[Country]				   ,
		[HomePhone]						= CP.[HomePhone]			   ,
		[WorkPhone]						= CP.[WorkPhone]			   ,
		[CellularPhone]					= CP.[CellularPhone]		   ,
		[Fax]							= CP.[Fax]					   ,
		[Email]							= CP.[Email]				   ,
		[OccupationCode]				= CP.[OccupationCode]		   ,
		[OverrideEligibilityFlag]		= CP.[OverrideEligibilityFlag] ,
		[OverrideZip]					= CP.[OverrideZip]			   ,
		[OverrideState]					= CP.[OverrideState]		   ,
		[HandiCapStatus]				= CP.[HandiCapStatus]		   ,
		[eeClassID]						= CP.[eeClassID]			   ,
		[PreviouseeClassID]				= CP.[PreviouseeClassID]	   ,
		-- [eePersonStatusID]				= CP.[eePersonStatusID]		   ,
		[PayCycleID]					= CP.[PayCycleID]			   ,
		[HoursWorkedPerWeek]			= CP.[HoursWorkedPerWeek]	   ,
		[PayCheckFreq]					= CP.[PayCheckFreq]			   ,
		[HireDate]						= CP.[HireDate]				   ,
		[LocationChangeDate]			= CP.[LocationChangeDate]	   ,
		[AddressChangeDate]				= CP.[AddressChangeDate]	   ,
		[AdjustedHireDate]				= CP.[AdjustedHireDate]		   ,
		[TerminationDate]				= 
			CASE
				WHEN t.[eePersonStatusID] = 1 THEN t.[TerminationDate]
				ELSE CP.[TerminationDate]
			END,
		[LastTerminationDate]			= CP.[LastTerminationDate]	   ,
		[RetirementDate]				= CP.[RetirementDate]			,
		[LeaveofAbsenceDate]			= CP.[LeaveofAbsenceDate]	   ,
		[LeaveofAbsenceReturnDate]		= CP.[LeaveofAbsenceReturnDate],
		[LTDDate]						= CP.[LTDDate]				   ,
		[LTDReturnDate]					= CP.[LTDReturnDate]		   ,
		[DeathDate]						= 
			CASE
				WHEN t.eePersonStatusID = 2 THEN t.[DeathDate]
				ELSE CP.[DeathDate]
			END,
		[ClassDate]						= CP.[ClassDate]			   ,
		[UserName]						= CP.[UserName]				   ,
		[LogonID]						= CP.[LogonID]				   ,
		[EmployerKey]					= CP.[EmployerKey]			   ,
		[LeaveOfAbsenceReason]			= CP.[LeaveOfAbsenceReason]	   ,
		[TerminationReason]				= CP.[TerminationReason]	   ,
		[MedicareABeginDate]			= CP.[MedicareABeginDate]	   ,
		[MedicareAEndDate]				= CP.[MedicareAEndDate]		   ,
		[MedicareBBegindate]			= CP.[MedicareBBegindate]	   ,
		[MedicareBEndDate]				= CP.[MedicareBEndDate]		   ,
		[MedicareNumber]				= CP.[MedicareNumber]		   ,
		[MedicareReason]				= CP.[MedicareReason]		   ,
		[HCEFlag]						= CP.[HCEFlag]				   ,
		[SSNFlag]						= CP.[SSNFlag]				   ,
		[IVRPin]						= CP.[IVRPin]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP
			ON CP.PersonsID = P.CampusPersonsID
		INNER JOIN #tempTable AS t
			ON t.PersonsID = P.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Update PersonAdditionalInfo50'

UPDATE	P
SET		EmployersID           	= CP.EmployersID           ,
		EthnicCode            	= CP.EthnicCode            ,
		CitizenshipStatus     	= CP.CitizenshipStatus     ,
		HealthRelatedCode     	= CP.HealthRelatedCode     ,
		Height                	= CP.Height                ,
		Weight                	= CP.Weight                ,
		SameMailingAddressFlag	= CP.SameMailingAddressFlag,
		MailingAddress        	= CP.MailingAddress        ,
		MailingAddress1       	= CP.MailingAddress1       ,
		MailingCity           	= CP.MailingCity           ,
		MailingState          	= CP.MailingState          ,
		MailingZip            	= CP.MailingZip            ,
		MailingCounty         	= CP.MailingCounty         ,
		MailingCountry        	= CP.MailingCountry 
FROM	PersonAdditionalInfo50 AS P
		INNER JOIN PersonAdditionalInfoCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
SET @varLogMsg = 'Update PersonOrgDateValue50'

UPDATE	P
SET
		EmployersID     		= CP.EmployersID     ,
		OrgDate1        		= CP.OrgDate1        ,
		OrgDate2        		= CP.OrgDate2        ,
		OrgDate3        		= CP.OrgDate3        ,
		OrgDate4        		= CP.OrgDate4        ,
		OrgDate5        		= CP.OrgDate5        ,
		EmployerKey     		= CP.EmployerKey 
FROM	PersonOrgDateValue50 AS P
		INNER JOIN PersonOrgDateValueCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Update PersonOrgValue50'

UPDATE	P
SET
		EmployersID				= CP.EmployersID,
		OrgField1ID				= CP.OrgField1ID,
		OrgField2ID				= CP.OrgField2ID,
		OrgField3ID				= CP.OrgField3ID,
		OrgField4ID				= CP.OrgField4ID,
		OrgField5ID				= CP.OrgField5ID,
		OrgField6ID				= CP.OrgField6ID,
		OrgField7ID				= CP.OrgField7ID,
		OrgField8ID				= CP.OrgField8ID,
		OrgField9ID				= CP.OrgField9ID,
		EmployerKey				= CP.EmployerKey
FROM	PersonOrgValue50 AS P
		INNER JOIN PersonOrgValueCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Update PersonSalaryIllustration50'

UPDATE	P
SET
		EmployersID          	= CP.EmployersID           , 
		WithHoldingStateCode  	= CP.WithHoldingStateCode  ,
		StateMaritalStatusID  	= CP.StateMaritalStatusID  ,
		GrossAnnualPay        	= CP.GrossAnnualPay        ,
		LocalTaxPercent       	= CP.LocalTaxPercent       ,
		LocalTaxDollarAmount  	= CP.LocalTaxDollarAmount  ,
		FederalExemptions     	= CP.FederalExemptions     ,
		StateExemptions       	= CP.StateExemptions       ,
		OtherDeductions       	= CP.OtherDeductions       ,
		BenefitBankAmount     	= CP.BenefitBankAmount     ,
		FicaMedicareFlag      	= CP.FicaMedicareFlag      ,
		FederalMaritalStatusID	= CP.FederalMaritalStatusID,
		GrossPayPeriodSalary  	= CP.GrossPayPeriodSalary  ,
		StateExceptions       	= CP.StateExceptions       ,
		StateExceptions1      	= CP.StateExceptions1      ,
		StateExceptions2      	= CP.StateExceptions2      ,
		StateExceptions3      	= CP.StateExceptions3      ,
		EmployerKey           	= CP.EmployerKey 
FROM	PersonSalaryIllustration50 AS P
		INNER JOIN PersonSalaryIllustrationCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Update PersonSalaryValue50'

UPDATE	P
SET
		EmployersID 	= CP.EmployersID ,
		Salary1Value	= CP.Salary1Value,
		Salary2Value	= CP.Salary2Value,
		Salary3Value	= CP.Salary3Value,
		Salary4Value	= CP.Salary4Value,
		Salary5Value	= CP.Salary5Value,
		Salary6Value	= CP.Salary6Value,
		Salary7Value	= CP.Salary7Value,
		EmployerKey 	= CP.EmployerKey 
FROM	PersonSalaryValue50 AS P
		INNER JOIN PersonSalaryValueCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Update PersonInfoValue50'

UPDATE	P
SET
		EmployersID		= CP.EmployersID,
		InfoField1 		= CP.InfoField1 ,
		InfoField2 		= CP.InfoField2 ,
		InfoField3 		= CP.InfoField3 ,
		InfoField4 		= CP.InfoField4 ,
		InfoField5 		= CP.InfoField5 ,
		InfoField6 		= CP.InfoField6 ,
		InfoField7 		= CP.InfoField7 ,
		InfoField8 		= CP.InfoField8 ,
		EmployerKey		= CP.EmployerKey
FROM	PersonInfoValue50 AS P
		INNER JOIN PersonInfoValueCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

drop table #tempTable


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
	6.2.4.2	If Salary1 is greater than Zero in Campus and Salary1 field 
	in the inbound file is equal to 0, Campus will not be updated. 
	Salary 1 will be updated in Campus by this interfaces at all other 
	cases.
*******************************************************************/

SET @varLogMsg = 'Update PersonSalaryValue50 6.2.4.2 '


UPDATE	Sal
SET		[Salary1Value] = Salc.[Salary1Value]
FROM	PersonSalaryValue50 AS Sal
		INNER JOIN PersonSalaryValueCampus AS SalC
			ON Sal.[CampusPersonsID] = SalC.[PersonsID]
WHERE	Sal.mapEmployersID = @intEmployersID
AND		Sal.mapJobsID = @intJobsID
AND		Sal.[Salary1Value] = 0
AND		SalC.[Salary1Value] > 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
6.2.5	If the Status Code in the Campus is LOA w/o Benefits (4) or 
		Termination with 4 months of extended Benefits (5) or 
		Termination with 3 months of extended Benefits (13) or 
		Termination with 2 months of extended Benefits (15) and the 
		Status Code in the interface does not match the status code 
		in Campus, this interface will not update the Status code, 
		LOA start date, LOA Return date, Termination Date, Death Date 
		or Retirement Date in Campus.
		
6.2.6	If the Status Code in the Campus is Terminated with Extended 
		Benefits (16) and the Status Code in the interface does not 
		match the status code in Campus, this interface will not 
		update the Status code or termination date in Campus.
		
6.2.7	This file will not update Infofield1 or Infofield2.
*******************************************************************/
SET @varLogMsg = 'Update Persons50 6.2.7 '

UPDATE	P
SET		[eePersonStatusID] = PC.[eePersonStatusID],
		[LeaveofAbsenceDate] = PC.[LeaveofAbsenceDate],
		[LeaveofAbsenceReturnDate] = PC.[LeaveofAbsenceReturnDate],
		[TerminationDate] = PC.[TerminationDate],
		[DeathDate] = PC.[DeathDate],
		[RetirementDate] = PC.[RetirementDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = P.[CampusPersonsID]
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		(
		PC.[eePersonStatusID] IN (4, 5, 13, 15) AND		
		PC.[eePersonStatusID] != P.[eePersonStatusID]
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END

SET @varLogMsg = 'Update Persons50 eePersonStatusID'

UPDATE	P
SET		[eePersonStatusID] = PC.[eePersonStatusID],
		[TerminationDate] = PC.[TerminationDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = P.[CampusPersonsID]
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		(
		PC.[eePersonStatusID] = 16 AND		
		PC.[eePersonStatusID] != P.[eePersonStatusID]
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/******************************************************************
		Section 6.2.7 
		When the Class Code changes from Class 1 Active(1) to 
		Class 3 Ineligible (3), or 3 to 1 the interface should update
		the corresponding class change dates as of the feed date

		TNB 20040615 CODECHANGE
		1.1.1 When the Class Code changes from Class 1 Active (1) to Class 3 Ineligible (3), or 3 to 1 the 
		interface should check whether the Retirement Date is populated in the file. If the Retirement Date 
		in the file is not null, then update the Class Date with the Retirement Date, else update the Class Date 
		with the file date.
*******************************************************************/
SET @varLogMsg = 'Update Persons50 ClassDate'


UPDATE	P
-- SET		[ClassDate] = GETDATE()
SET		[ClassDate] = ISNULL(P.[RetirementDate], GETDATE())
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
AND		(
			(
				PC.[eeClassID] 	= 1 AND
				P.[eeClassID] 	= 2 
			) OR
			(
				PC.[eeClassID] 	= 2 AND
				P.[eeClassID] 	= 1 
			)
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


/******************************************************************
		Section 6.2.8
		If the Class Code in the database is Class 2 Retired (2)
		this interface will not update any Employee data in Campus
*******************************************************************/
-- Class 2 Retired

-- Create a temp table to hold PersonsID, eeClassID
create table #tempTable2
      (
      PersonsID int, 
      eeClassID int
      )


-- Populate temp table with data
INSERT	INTO #tempTable2 

SELECT	PC.[PersonsID],
		PC.[eeClassID]
FROM	PersonsCampus AS PC
		INNER JOIN camClasses AS C 	ON	C.[EmployersID]	= 	PC.[EmployersID]
									AND	C.[eeClassID]	= 	PC.[eeClassID]
									AND	C.[EmployerKey]	=	'2'
WHERE	PC.[mapJobsID] = @intJobsID
-- AND		[eeClassID] = 34
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
SET @varLogMsg = 'Insert Persons50 Class2'

UPDATE	P
SET		[EmployersLocationID]			= CP.[EmployersLocationID]	   ,
		[MapperID]						= CP.[MapperID]				   ,
		[eeSalutationID]				= CP.[eeSalutationID]		   ,
		[FirstName]						= CP.[FirstName]			   ,
		[MiddleName]					= CP.[MiddleName]			   ,
		[LastName]						= CP.[LastName]				   ,
		[NameSuffix]					= CP.[NameSuffix]			   ,
		[eeGenderID]					= CP.[eeGenderID]			   ,
		[SSN]							= CP.[SSN]					   ,
		[TaxID]							= CP.[TaxID]				   ,
		[DateOfBirth]					= CP.[DateOfBirth]			   ,
		[BirthState]					= CP.[BirthState]			   ,
		[eeMaritalStatusID]				= CP.[eeMaritalStatusID]	   ,
		[Title]							= CP.[Title]				   ,
		[Department]					= CP.[Department]			   ,
		[Address]						= CP.[Address]				   ,
		[Address2]						= CP.[Address2]				   ,
		[City]							= CP.[City]					   ,
		[State]							= CP.[State]				   ,
		[Zip]							= CP.[Zip]					   ,
		[County]						= CP.[County]				   ,
		[Country]						= CP.[Country]				   ,
		[HomePhone]						= CP.[HomePhone]			   ,
		[WorkPhone]						= CP.[WorkPhone]			   ,
		[CellularPhone]					= CP.[CellularPhone]		   ,
		[Fax]							= CP.[Fax]					   ,
		[Email]							= CP.[Email]				   ,
		[OccupationCode]				= CP.[OccupationCode]		   ,
		[OverrideEligibilityFlag]		= CP.[OverrideEligibilityFlag] ,
		[OverrideZip]					= CP.[OverrideZip]			   ,
		[OverrideState]					= CP.[OverrideState]		   ,
		[HandiCapStatus]				= CP.[HandiCapStatus]		   ,
		[eeClassID]						= CP.[eeClassID]			   ,
		[PreviouseeClassID]				= CP.[PreviouseeClassID]	   ,
		[eePersonStatusID]				= CP.[eePersonStatusID]		   ,
		[PayCycleID]					= CP.[PayCycleID]			   ,
		[HoursWorkedPerWeek]			= CP.[HoursWorkedPerWeek]	   ,
		[PayCheckFreq]					= CP.[PayCheckFreq]			   ,
		[HireDate]						= CP.[HireDate]				   ,
		[LocationChangeDate]			= CP.[LocationChangeDate]	   ,
		[AddressChangeDate]				= CP.[AddressChangeDate]	   ,
		[AdjustedHireDate]				= CP.[AdjustedHireDate]		   ,
		[TerminationDate]				= CP.[TerminationDate]		   ,
		[LastTerminationDate]			= CP.[LastTerminationDate]	   ,
		[RetirementDate]				= CP.[RetirementDate]		   ,
		[LeaveofAbsenceDate]			= CP.[LeaveofAbsenceDate]	   ,
		[LeaveofAbsenceReturnDate]		= CP.[LeaveofAbsenceReturnDate],
		[LTDDate]						= CP.[LTDDate]				   ,
		[LTDReturnDate]					= CP.[LTDReturnDate]		   ,
		[DeathDate]						= CP.[DeathDate]			   ,
		[ClassDate]						= CP.[ClassDate]			   ,
		[UserName]						= CP.[UserName]				   ,
		[LogonID]						= CP.[LogonID]				   ,
		[EmployerKey]					= CP.[EmployerKey]			   ,
		[LeaveOfAbsenceReason]			= CP.[LeaveOfAbsenceReason]	   ,
		[TerminationReason]				= CP.[TerminationReason]	   ,
		[MedicareABeginDate]			= CP.[MedicareABeginDate]	   ,
		[MedicareAEndDate]				= CP.[MedicareAEndDate]		   ,
		[MedicareBBegindate]			= CP.[MedicareBBegindate]	   ,
		[MedicareBEndDate]				= CP.[MedicareBEndDate]		   ,
		[MedicareNumber]				= CP.[MedicareNumber]		   ,
		[MedicareReason]				= CP.[MedicareReason]		   ,
		[HCEFlag]						= CP.[HCEFlag]				   ,
		[SSNFlag]						= CP.[SSNFlag]				   ,
		[IVRPin]						= CP.[IVRPin]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable2 AS t
			ON t.PersonsID = P.CampusPersonsID
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Insert PersonAdditionalInfo50 Class2'

UPDATE	P
SET		EmployersID           	= CP.EmployersID           ,
		EthnicCode            	= CP.EthnicCode            ,
		CitizenshipStatus     	= CP.CitizenshipStatus     ,
		HealthRelatedCode     	= CP.HealthRelatedCode     ,
		Height                	= CP.Height                ,
		Weight                	= CP.Weight                ,
		SameMailingAddressFlag	= CP.SameMailingAddressFlag,
		MailingAddress        	= CP.MailingAddress        ,
		MailingAddress1       	= CP.MailingAddress1       ,
		MailingCity           	= CP.MailingCity           ,
		MailingState          	= CP.MailingState          ,
		MailingZip            	= CP.MailingZip            ,
		MailingCounty         	= CP.MailingCounty         ,
		MailingCountry        	= CP.MailingCountry 
FROM	PersonAdditionalInfo50 AS P
		INNER JOIN PersonAdditionalInfoCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable2 AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Insert PersonOrgDateValue50 Class2'

UPDATE	P
SET
		EmployersID     		= CP.EmployersID     ,
		OrgDate1        		= CP.OrgDate1        ,
		OrgDate2        		= CP.OrgDate2        ,
		OrgDate3        		= CP.OrgDate3        ,
		OrgDate4        		= CP.OrgDate4        ,
		OrgDate5        		= CP.OrgDate5        ,
		EmployerKey     		= CP.EmployerKey 
FROM	PersonOrgDateValue50 AS P
		INNER JOIN PersonOrgDateValueCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable2 AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Insert PersonOrgValue50 Class2'

UPDATE	P
SET
		EmployersID				= CP.EmployersID,
		OrgField1ID				= CP.OrgField1ID,
		OrgField2ID				= CP.OrgField2ID,
		OrgField3ID				= CP.OrgField3ID,
		OrgField4ID				= CP.OrgField4ID,
		OrgField5ID				= CP.OrgField5ID,
		OrgField6ID				= CP.OrgField6ID,
		OrgField7ID				= CP.OrgField7ID,
		OrgField8ID				= CP.OrgField8ID,
		OrgField9ID				= CP.OrgField9ID,
		EmployerKey				= CP.EmployerKey
FROM	PersonOrgValue50 AS P
		INNER JOIN PersonOrgValueCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable2 AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Insert PersonSalaryIllustration50 Class2'

UPDATE	P
SET
		EmployersID          	= CP.EmployersID           , 
		WithHoldingStateCode  	= CP.WithHoldingStateCode  ,
		StateMaritalStatusID  	= CP.StateMaritalStatusID  ,
		GrossAnnualPay        	= CP.GrossAnnualPay        ,
		LocalTaxPercent       	= CP.LocalTaxPercent       ,
		LocalTaxDollarAmount  	= CP.LocalTaxDollarAmount  ,
		FederalExemptions     	= CP.FederalExemptions     ,
		StateExemptions       	= CP.StateExemptions       ,
		OtherDeductions       	= CP.OtherDeductions       ,
		BenefitBankAmount     	= CP.BenefitBankAmount     ,
		FicaMedicareFlag      	= CP.FicaMedicareFlag      ,
		FederalMaritalStatusID	= CP.FederalMaritalStatusID,
		GrossPayPeriodSalary  	= CP.GrossPayPeriodSalary  ,
		StateExceptions       	= CP.StateExceptions       ,
		StateExceptions1      	= CP.StateExceptions1      ,
		StateExceptions2      	= CP.StateExceptions2      ,
		StateExceptions3      	= CP.StateExceptions3      ,
		EmployerKey           	= CP.EmployerKey 
FROM	PersonSalaryIllustration50 AS P
		INNER JOIN PersonSalaryIllustrationCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable2 AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Insert PersonSalaryValue50 Class2'

UPDATE	P
SET
		EmployersID 	= CP.EmployersID ,
		Salary1Value	= CP.Salary1Value,
		Salary2Value	= CP.Salary2Value,
		Salary3Value	= CP.Salary3Value,
		Salary4Value	= CP.Salary4Value,
		Salary5Value	= CP.Salary5Value,
		Salary6Value	= CP.Salary6Value,
		Salary7Value	= CP.Salary7Value,
		EmployerKey 	= CP.EmployerKey 
FROM	PersonSalaryValue50 AS P
		INNER JOIN PersonSalaryValueCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable2 AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Insert PersonInfoValue50 Class2'


UPDATE	P
SET
		EmployersID		= CP.EmployersID,
		InfoField1 		= CP.InfoField1 ,
		InfoField2 		= CP.InfoField2 ,
		InfoField3 		= CP.InfoField3 ,
		InfoField4 		= CP.InfoField4 ,
		InfoField5 		= CP.InfoField5 ,
		InfoField6 		= CP.InfoField6 ,
		InfoField7 		= CP.InfoField7 ,
		InfoField8 		= CP.InfoField8 ,
		EmployerKey		= CP.EmployerKey
FROM	PersonInfoValue50 AS P
		INNER JOIN PersonInfoValueCampus AS CP
			ON CP.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN #tempTable2 AS t
			ON t.[PersonsID] = P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

drop table #tempTable2



IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/******************************************************************
		If the Orgfield4 in the H01 is null, 
		then do nothing (do not update the Orgfield 4 in Campus to null). 
*******************************************************************/
SET @varLogMsg = 'Orgfield4 update PersonOrgValue50'

UPDATE	P
SET
		[OrgField4ID]	= 	CP.[OrgField4ID]
FROM	PersonOrgValue50 AS P
		INNER JOIN PersonOrgValueCampus AS CP
			ON CP.[PersonsID] = ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[OrgField4ID] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

-- UserName & Logon ID will be update in sp_update_MapperData
/******************************************************************
		Set UserName = Campus UserName if Mapper's UserName is null
*******************************************************************/
/*
UPDATE	P
SET		[UserName]	= 	CP.[UserName]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
										AND CP.[EmployersID] 	= 	P.[EmployersID]
										AND CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[UserName] 		IS 	NOT NULL
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[UserName] IS NULL
*/

/******************************************************************
		Set LogonID = Campus LogonID if Mapper's LogonID is null
*******************************************************************/
/*
UPDATE	P
SET		[LogonID]	= 	CP.[LogonID]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
										AND CP.[EmployersID] 	= 	P.[EmployersID]
										AND CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[LogonID] 		IS 	NOT NULL
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[LogonID] IS NULL
*/

---------------------------------------------------------------------------- 
/*  Logic to raise a warning for any Employee Termed in Campus in the last 
    two (2) years that IS NOT included in the Inbound file. 
    njohnson 03/08/2004                                                    */ 
 
SET @varLogMsg = 'IDENTITY_INSERT BAFFInEmployees ON' 
SET IDENTITY_INSERT BAFFInEmployees ON 
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
 
 
-- Cursor variables. 
DECLARE 	@Err_mapFileLoadLogID int, 
		 @Err_PersonsID int, 
		 @Err_FirstName varchar(255), 
		 @Err_MiddleName varchar(255), 
		 @Err_LastName varchar(255), 
		 @Err_SSN varchar(15), 
		 @Err_eePersonStatusID int, 
		 @Err_TerminationDate varchar(24) 
 
-- Variable for Record Number (gets max() and then increments). 
DECLARE @Err_RecordID int 

SELECT 	@Err_RecordID = MAX(BI_EMP.RecordID) 
FROM 	BAFFInEmployees BI_EMP 
WHERE 	BI_EMP.mapEmployersID = @intEmployersID 
AND 	BI_EMP.mapJobsID = @intJobsID 

SET @Err_RecordID = ISNULL(@Err_RecordID, 0) 
 
-- Open a Cursor for all Termed records in Campus less than 2 years old 
-- that DO NOT appear in the inbound file. 
DECLARE ErrCursor CURSOR FAST_FORWARD FOR 

SELECT 	PC.mapFileLoadLogID, 
		PC.PersonsID, 
		PC.FirstName, 
		PC.MiddleName, 
		PC.LastName, 
		PC.SSN, 
		PC.eePersonStatusID, 
		CONVERT(varchar, PC.TerminationDate, 101)  		--PC.TerminationDate 
FROM 	PersonsCampus PC 
WHERE 	(
				PC.TerminationDate is null   --  Active Employees 
			OR (
					PC.TerminationDate is not null   --  Termed Employees termed < 2 years ago 
				AND DATEDIFF(d, PC.TerminationDate, GETDATE()) < 730
				)
		) 
 AND 	PC.mapJobsID = @intJobsID 
 AND 	PC.SSN NOT IN 
		(     -- record in Campus, not in inbound file. 
			SELECT DISTINCT P50.SSN FROM Persons50 P50 
			WHERE mapJobsID = @intJobsID 
		)
 AND	PC.SSN NOT IN
 		(
 			  -- record in Campus, not in inbound file. 
			SELECT DISTINCT DIBE.SSN FROM DataInBAFFEmployees DIBE 
			WHERE mapJobsID = @intJobsID 
		)
 
OPEN ErrCursor 

FETCH NEXT FROM ErrCursor INTO 
 @Err_mapFileLoadLogID, @Err_PersonsID, @Err_FirstName, @Err_MiddleName, 
 @Err_LastName, @Err_SSN, @Err_eePersonStatusID,  @Err_TerminationDate 
 
WHILE @@FETCH_STATUS=0 
BEGIN 
 -- This cursor does three things: 
 --   1. Inserts a row for the 'bad' record into BAFFInEmployees. 
 --   2. Inserts a row for the 'bad' record into ArchiveBAFFInEmployees. 
 --   3. Calls sp_map_InsertError to write the error. 
 -- Since the record is already in Campus and NOT in the inbound file, 
 -- this error is only a warning that gets written to the error file, 
 -- and nothing gets updated. 
 SET @Err_RecordID = @Err_RecordID + 1 
 FETCH NEXT FROM ErrCursor INTO 
  @Err_mapFileLoadLogID, @Err_PersonsID, @Err_FirstName, @Err_MiddleName, 
  @Err_LastName, @Err_SSN, @Err_eePersonStatusID,  @Err_TerminationDate 
 -- Insert 'bad' record into BAFFInEmployees. 
 INSERT INTO BAFFInEmployees (mapEmployersID, mapJobsID, mapFileLoadLogID, 
     RecordID, PersonsID, RecordType, FirstName, MiddleName, 
     LastName, SSN, PersonStatusID, TerminationDate, ErrorFlag) 
 VALUES (@intEmployersID, @intJobsID, @Err_mapFileLoadLogID, @Err_RecordID, 
  @Err_PersonsID, 'EM', @Err_FirstName, @Err_MiddleName, @Err_LastName, 
  @Err_SSN, @Err_eePersonStatusID,  @Err_TerminationDate, '50015') 
 
 -- Insert 'bad' record into BAFFInEmployees. 
 INSERT INTO ArchiveBAFFInEmployees (mapEmployersID, mapJobsID, mapFileLoadLogID, 
     RecordID, PersonsID, RecordType, FirstName, MiddleName, 
     LastName, SSN, PersonStatusID, TerminationDate, ErrorFlag) 
 VALUES (@intEmployersID, @intJobsID, @Err_mapFileLoadLogID, @Err_RecordID, 
  @Err_PersonsID, 'EM', @Err_FirstName, @Err_MiddleName, @Err_LastName, 
  @Err_SSN, @Err_eePersonStatusID,  @Err_TerminationDate, '50015') 
 
 -- Call sp_map_InsertError to write the error. 
 EXEC sp_map_InsertError @intJobsID, 'Employee_In_Campus_Not_In_H01', 
    @Err_RecordID, 'TerminationDate', 'BAFFInEmployees', 
    @Err_TerminationDate, 'W', 0, 1 
END 
 
CLOSE ErrCursor 
DEALLOCATE ErrCursor 

SET @varLogMsg = 'IDENTITY_INSERT BAFFInEmployees OFF' 
SET IDENTITY_INSERT BAFFInEmployees OFF 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
------------------------------------------------------------------------ 


-- Insert records into mapErrors for any "new" term record which has Term date greater
-- than 30 days in the past (do not error the record itself because we DO want to 
-- update Campus.
SET @varLogMsg = 'Insert into mapErrors' 

INSERT INTO mapErrors 
	SELECT 	272, 50016, E.RecordID, 'TerminationDate', 'BAFFInEmployees', Null, 'E', 0, 1 
	FROM	BAFFInEmployees E
	JOIN	PersonsCampus P ON E.mapJobsID = P.mapJobsID
				AND E.SSN = P.SSN
	WHERE 	P.TerminationDate IS NULL
	AND	DATEDIFF(dd, ISNULL(E.TerminationDate, GETDATE()), GETDATE()) > 30
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END

------------------------------------------------------------------------ 



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Update Mapper Persons50 table with data from Campus'
			WHEN 2 THEN 'Error There was a Problem Update Salary1 value with data from Campus'
			WHEN 3 THEN 'Error There was a Problem Update LeaveofAbsenceDate value with data from Campus'
			WHEN 4 THEN 'Error There was a Problem Update TerminationDate value with data from Campus'
			WHEN 5 THEN 'Error There was a Problem Update ClassDate value with data from Campus'
			WHEN 6 THEN 'Error There was a Problem Update Mapper Persons50 table with data from Campus 2'
			WHEN 7 THEN 'Error There was a Problem Update Warning Report'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

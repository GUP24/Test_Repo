CREATE PROCEDURE stage.sp_Update_Mapper_Data_ICW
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

Authors	:	Hung Bui		02/05/2003

History:	Hung Bui		02/05/2003		Created
			Hung Bui		Modified		04/25/2003
											5.0
			Thuy Bui		11/14/2003		Modified
											If the Status Code in the file is Termination (1)
											this interface will not update any Employee 
											Demographic data in Campus except for the person 
											status field and corresponding date field.

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_ICW 25, 270
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 25
	SET @intJobsID 				= 270
*/


/******************************************************************
6.2.3	ICW will not be sending LOA DateÆs on the file for employees 
		going from LOA to Active.  Only the LOA Return Date will be 
		populated.  For employees going from Active to LOA, LOA Dates 
		will be provided.
*******************************************************************/
/*
UPDATE	E
SET		[LeaveOfAbsenceDate] = PC.[LeaveOfAbsenceDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = P.[CampusPersonsID]
		INNER JOIN BAFFInEmployees AS E
			ON E.[SSN] = P.[SSN]
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.[LeaveOfAbsenceReturnDate] IS NOT NULL
AND		ISNULL(P.[LeaveOfAbsenceDate], '') != ISNULL(PC.[LeaveOfAbsenceDate], '')


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
*/


/******************************************************************
		Run LOA edit check
*******************************************************************/
/*
EXEC sp_ec_IllogicalDateCondition_LOADate_LOARetDate 	@intJobsID, 
														'BAFFInEmployees', 
														'LeaveOfAbsenceDate', 
														'LeaveOfAbsenceReturnDate'
*/


/*************************************************************************
		Remove bad LOA records from Persons50 table
*************************************************************************/
/*
DELETE	P
FROM	Persons50 AS P
		INNER JOIN BAFFInEmployees AS E
			ON E.[SSN] = P.[SSN]
		INNER JOIN mapErrors AS ER
			ON ER.[mapJobsID] = E.[mapJobsID]
			AND ER.[RecordID] = E.[RecordID]
WHERE	P.[mapJobsID] = @intJobsID
AND		ER.[mapErrorCodesID] = 43						-- sp_ec_IllogicalDateCondition_LOADate_LOARetDate error
*/


/******************************************************************
Details:  
Changed 6.2.4 stating that class ID and Class Date will not be updated 
when the employee goes from Active to Terminated to All fields should 
not be updated when an employee goes from Active to Terminated
*******************************************************************/
/*
DELETE	P
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID] = 1
AND		PC.[eePersonStatusID] = 14
*/


-- Status is Termination, Death, or Retirement

-- Create a temp table to hold PersonsID, PersonStatusID, TerminationDate, DeathDate, RetirementDate
create table #tempTable
      (
      PersonsID 		int, 
      eePersonStatusID 	int, 
      TerminationDate 	smalldatetime
      )


-- Populate temp table with data
INSERT	INTO #tempTable      

SELECT	CampusPersonsID,
		eePersonStatusID,
		TerminationDate
FROM	Persons50
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CampusPersonsID IS NOT NULL			-- Existing records
AND		eePersonStatusID = 1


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
			ON CP.PersonsID = P.CampusPersonsID
		INNER JOIN #tempTable AS t
			ON t.PersonsID = P.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.eePersonStatusID IN (1, 2, 3)

drop table #tempTable


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Update LeaveOfAbsenceDate with data from Campus'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

CREATE PROCEDURE stage.sp_Update_Mapper_Data_CVS_Caremark_H01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD for CVS/Caremark

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	TD #3467		05/06/2009

History:	Richard W Collins	TD #3528 		07/14/2009
			Added logic to handle Class 9 Ineligible EE
			
			Richard W Collins	TD #3657 		10/30/2009
			Added Class Date Logic to use File Run Date on Class Changes

			Gopala				TD #3728		01/14/2010
			Commented out logic to mark LOAs as processed since we will now be updating Campus with new LOAs 
			(treat them the same way as active employees)

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_CVS_Caremark_H01 105, 1087
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intmapErrorCodesID		int
DECLARE @cErrorTypeDflt			char(1)
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 105
	SET @intJobsID 				= 1087
*/
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
DECLARE @intLogLoadID			int


SET @varStoredProc = 'sp_Update_Mapper_Data_CVS_Caremark_H01'


/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get Load Log ID', 1


/*************************************************************************
	Set Hire Date  when blank for BAFF Class ID 9
*************************************************************************/

SET @varLogMsg = 'Set Person Record to Campus data for BAFF Class ID 9'

UPDATE	P
SET 	EmployersLocationID = PC.EmployersLocationID,
		eeSalutationID = PC.eeSalutationID,
		FirstName = PC.FirstName,
		MiddleName = PC.MiddleName,
		LastName = PC.LastName,
		NameSuffix = PC.NameSuffix,
		eeGenderID = PC.eeGenderID,
		DateOfBirth = PC.DateOfBirth,
		BirthState = PC.BirthState,
		eeMaritalStatusID = PC.eeMaritalStatusID,
		Title = PC.Title,
		Department = PC.Department,
		Address = PC.Address,
		Address2 = PC.Address2,
		City = PC.City,
		State = PC.State,
		Zip = PC.Zip,
		County = PC.County,
		Country = PC.Country,
		HomePhone = PC.HomePhone,
		WorkPhone = PC.WorkPhone,
		CellularPhone = PC.CellularPhone,
		Fax = PC.Fax,
		Email = PC.Email,
		OccupationCode = PC.OccupationCode,
		OverrideEligibilityFlag = PC.OverrideEligibilityFlag,
		OverrideZip = PC.OverrideZip,
		OverrideState = PC.OverrideState,
		HandiCapStatus = PC.HandiCapStatus,
		eePersonStatusID = PC.eePersonStatusID,
		PayCycleID = PC.PayCycleID,
		HoursWorkedPerWeek = PC.HoursWorkedPerWeek,
		PayCheckFreq = PC.PayCheckFreq,
		HireDate = PC.HireDate,
		LocationChangeDate = PC.LocationChangeDate,
		AddressChangeDate = PC.AddressChangeDate,
		AdjustedHireDate = PC.AdjustedHireDate,
		TerminationDate = PC.TerminationDate,
		LastTerminationDate = PC.LastTerminationDate,
		RetirementDate = PC.RetirementDate,
		LeaveofAbsenceDate = PC.LeaveofAbsenceDate,
		LeaveofAbsenceReturnDate = PC.LeaveofAbsenceReturnDate,
		LTDDate = PC.LTDDate,
		LTDReturnDate = PC.LTDReturnDate,
		DeathDate = PC.DeathDate,
		ClassDate = CASE WHEN P.ClassDate IS NULL THEN PC.ClassDate ELSE P.ClassDate END,
		UserName = PC.UserName,
		LogonID = PC.LogonID,
		EmployerKey = PC.EmployerKey,
		LeaveOfAbsenceReason = PC.LeaveOfAbsenceReason,
		TerminationReason = PC.TerminationReason,
		MedicareABeginDate = PC.MedicareABeginDate,
		MedicareAEndDate = PC.MedicareAEndDate,
		MedicareBBegindate = PC.MedicareBBegindate,
		MedicareBEndDate = PC.MedicareBEndDate,
		MedicareNumber = PC.MedicareNumber,
		MedicareReason = PC.MedicareReason,
		HCEFlag = PC.HCEFlag,
		SSNFlag = PC.SSNFlag,
		IVRPin = PC.IVRPin,
		DataChangeDate = getdate()
FROM	Persons50 P
		INNER JOIN camClasses CL
			ON CL.eeClassID = P.eeClassID
		INNER JOIN PersonsCampus PC
			ON P.SSN = PC.SSN
WHERE	P.[mapJobsID] = @intJobsID
AND		CL.[EmployerKey] = '9'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	Do not Process Data for Records on LOA without a Persons Record in Campus
	-- QC#3728 - Sending LOAs even if they are not in Campus
*************************************************************************/

/*
SET @varLogMsg = 'Do not New Hires on LOA - Persons50'

UPDATE	P
SET		ChangeFlag = 'P'
FROM	Persons50 P
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
WHERE	P.mapJobsID = @intJobsID 
AND		PC.PersonsID IS NULL
AND		P.eePersonStatusID = 4
AND		ISNULL(P.ChangeFlag,'') != 'P'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'Do not New Hires on LOA - PersonSalaryValue50'

UPDATE	PSV
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = P.PersonsID
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
WHERE	P.mapJobsID = @intJobsID 
AND		PC.PersonsID IS NULL
AND		P.eePersonStatusID = 4
AND		ISNULL(PSV.ChangeFlag,'') != 'P'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
SET @varLogMsg = 'Do not New Hires on LOA - PersonInfoValue50'

UPDATE	PIV
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonInfoValue50 PIV
			ON PIV.PersonsID = P.PersonsID
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
WHERE	P.mapJobsID = @intJobsID 
AND		PC.PersonsID IS NULL
AND		P.eePersonStatusID = 4
AND		ISNULL(PIV.ChangeFlag,'') != 'P'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'Do not New Hires on LOA - PersonOrgDateValue50'

UPDATE	POD
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonOrgDateValue50 POD
			ON POD.PersonsID = P.PersonsID
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
WHERE	P.mapJobsID = @intJobsID 
AND		PC.PersonsID IS NULL
AND		P.eePersonStatusID = 4
AND		ISNULL(POD.ChangeFlag,'') != 'P'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
SET @varLogMsg = 'Do not New Hires on LOA - PersonOrgValue50'

UPDATE	POV
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonOrgValue50 POV
			ON POV.PersonsID = P.PersonsID
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
WHERE	P.mapJobsID = @intJobsID 
AND		PC.PersonsID IS NULL
AND		P.eePersonStatusID = 4
AND		ISNULL(POV.ChangeFlag,'') != 'P'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
SET @varLogMsg = 'Do not New Hires on LOA - PersonAdditionalInfo50'

UPDATE	PAI
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonAdditionalInfo50 PAI
			ON PAI.PersonsID = P.PersonsID
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
WHERE	P.mapJobsID = @intJobsID 
AND		PC.PersonsID IS NULL
AND		P.eePersonStatusID = 4
AND		ISNULL(PAI.ChangeFlag,'') != 'P'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
SET @varLogMsg = 'Do not New Hires on LOA - PersonSalaryIllustration50'

UPDATE	PSI
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonSalaryIllustration50 PSI
			ON PSI.PersonsID = P.PersonsID
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
WHERE	P.mapJobsID = @intJobsID 
AND		PC.PersonsID IS NULL
AND		P.eePersonStatusID = 4
AND		ISNULL(PSI.ChangeFlag,'') != 'P'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
*/

--TD #3657
SET @varLogMsg = 'Set Class Date to File Run Date on ClassChange'

UPDATE	P
SET		ClassDate = convert(varchar,getdate(),101)
FROM	Persons50 P
		INNER JOIN PersonsCampus PC
			ON P.[SSN] = PC.[SSN]
WHERE	P.mapJobsID = @intJobsID 
AND		PC.[eeClassID] != P.[eeClassID]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	
RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating Persons Data on LOA'

		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

CREATE PROCEDURE stage.sp_Update_Mapper_Data_MKI
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will perform final data updates prior to loading
			demographic data for MKI to Campus

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			01/21/2005

History:	Thuy Bui			01/21/2005	Created

			Richard W Collins	01/17/2007	Modified	TD #2075 and ITG #46912
			Do not load if EE already in Death status

			Richard W Collins	03/04/2008	Modified	TD #2892 and ITG #75942
			Per Jay Ross: Modified Death status logic
			
			"If a consultant has a status of Death (eePersonStatusID=2) on Campus 
			the record on the file should be ignored so it does not overwrite the Death status on Campus."
			
Notes:		

Sample:

exec 	sp_Update_Mapper_Data_MKI 65, 625
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @intLogLoadID 	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 	65
	SET @intJobsID 				= 	625
*/

DECLARE @varLogMsg				varchar(200)
DECLARE @varStoredProc			varchar(50)


SET @varStoredProc = 'sp_Update_Mapper_Data_MKI'

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


/*************************************************************************
		New employee cannot have invalid date
*************************************************************************/


SET @varLogMsg = 'New employee cannot have invalid date'

UPDATE	P
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P
WHERE	P.[mapJobsID] 			= 	@intJobsID
AND		P.[CampusPersonsID] 	IS 	NULL			
AND		(
			[DateOfBirth]				=	'01/01/1900'	OR
			[HireDate]					=	'01/01/1900'	OR
			[LocationChangeDate]		=	'01/01/1900'	OR
			[AddressChangeDate]			=	'01/01/1900'	OR
			[AdjustedHireDate]			=	'01/01/1900'	OR
			[TerminationDate]			=	'01/01/1900'	OR
			[LastTerminationDate]		=	'01/01/1900'	OR
			[RetirementDate]			=	'01/01/1900'	OR
			[LeaveofAbsenceDate]		=	'01/01/1900'	OR
			[LeaveofAbsenceReturnDate]	=	'01/01/1900'	OR
			[LTDDate]					=	'01/01/1900'	OR
			[LTDReturnDate]				=	'01/01/1900'	OR
			[DeathDate]					=	'01/01/1900'	OR
			[ClassDate]					=	'01/01/1900'	
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



DECLARE @intmapErrorCodesID 	int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_MKI_H01_Invalid_Date'




SET @varLogMsg = 'Error EE with invalid date - Update ErrorFlag'

UPDATE	BE
SET		[ErrorFlag] = @intmapErrorCodesID
FROM	Persons50 AS P
		INNER JOIN BAFFInEmployees AS BE	ON	BE.[mapJobsID]	=	P.[mapJobsID]
											AND	BE.[PersonsID] 	= 	P.[PersonsID]
WHERE	P.[mapJobsID] 	= 	@intJobsID
AND		P.[ChangeFlag] 	= 	'E'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	


SET @varLogMsg = 'Error EE with invalid date - Insert into mapErrors'


INSERT INTO mapErrors  
	
SELECT 	@intJobsID, 
		@intmapErrorCodesID, 
		E.RecordID, 
		'DateOfBirth', 
		'BAFFInEmployees', 
		Null, 
		@cErrorTypeDflt, 
		@iInternalReviewDflt,
		@iExternalReviewDflt
FROM	BAFFInEmployees E
WHERE 	[mapJobsID] = @intJobsID
AND		[ErrorFlag] = @intmapErrorCodesID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



SET @varLogMsg = 'Delete EE with invalid date from Persons50'

DELETE
FROM	Persons50
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ChangeFlag] 	= 	'E'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



/*************************************************************************
	TD #2075 and ITG #46912

	Do not load if EE already in Death status
*************************************************************************/
/*

-- REMOVED per TD #2892

SET @varLogMsg = 'Do not load if EE already in Death status - Mark Persons50 as P'

UPDATE	P
SET		ChangeFlag = 'P'
FROM	Persons50 P
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


	
*/
/*************************************************************************
	TD #2892 and ITG #75942

	Do not modify Campus if EE is already in Death status on Campus
*************************************************************************/

SET @varLogMsg = 'Do not modify Campus if EE is already in Death status on Campus - Mark Persons50 as P'

UPDATE	P
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonsCampus PC
			ON 	P.mapJobsID 	= 	PC.mapJobsID
			AND	P.SSN 			= 	PC.SSN
WHERE	P.[mapJobsID] = @intJobsID
AND		PC.[eePersonStatusID] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
	
SET @varLogMsg = 'Do not modify Campus if EE is already in Death status on Campus - Mark PersonSalaryValue50 as P'

UPDATE	PSV
SET		ChangeFlag = 'P'
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 P
			ON 	PSV.mapJobsID 	= 	P.mapJobsID
			AND	PSV.CampusPersonsID = P.CampusPersonsID
		INNER JOIN PersonsCampus PC
			ON 	P.mapJobsID 	= 	PC.mapJobsID
			AND	P.SSN 			= 	PC.SSN
WHERE	P.[mapJobsID] = @intJobsID
AND		PC.[eePersonStatusID] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
SET @varLogMsg = 'Do not modify Campus if EE is already in Death status on Campus - Mark PersonInfoValue50 as P'

UPDATE	PIV
SET		ChangeFlag = 'P'
FROM	PersonInfoValue50 PIV
		INNER JOIN Persons50 P
			ON 	PIV.mapJobsID 	= 	P.mapJobsID
			AND	PIV.CampusPersonsID = P.CampusPersonsID
		INNER JOIN PersonsCampus PC
			ON 	P.mapJobsID 	= 	PC.mapJobsID
			AND	P.SSN 			= 	PC.SSN
WHERE	P.[mapJobsID] = @intJobsID
AND		PC.[eePersonStatusID] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
SET @varLogMsg = 'Do not modify Campus if EE is already in Death status on Campus - Mark PersonOrgDateValue50 as P'

UPDATE	POD
SET		ChangeFlag = 'P'
FROM	PersonOrgDateValue50 POD
		INNER JOIN Persons50 P
			ON 	POD.mapJobsID 	= 	P.mapJobsID
			AND	POD.CampusPersonsID = P.CampusPersonsID
		INNER JOIN PersonsCampus PC
			ON 	P.mapJobsID 	= 	PC.mapJobsID
			AND	P.SSN 			= 	PC.SSN
WHERE	P.[mapJobsID] = @intJobsID
AND		PC.[eePersonStatusID] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

SET @varLogMsg = 'Do not modify Campus if EE is already in Death status on Campus - Mark PersonOrgValue50 as P'

UPDATE	POV
SET		ChangeFlag = 'P'
FROM	PersonOrgValue50 POV
		INNER JOIN Persons50 P
			ON 	POV.mapJobsID 	= 	P.mapJobsID
			AND	POV.CampusPersonsID = P.CampusPersonsID
		INNER JOIN PersonsCampus PC
			ON 	P.mapJobsID 	= 	PC.mapJobsID
			AND	P.SSN 			= 	PC.SSN
WHERE	P.[mapJobsID] = @intJobsID
AND		PC.[eePersonStatusID] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


SET @varLogMsg = 'Do not modify Campus if EE is already in Death status on Campus - Mark PersonSalaryIllustration50 as P'

UPDATE	PSI
SET		ChangeFlag = 'P'
FROM	PersonSalaryIllustration50 PSI
		INNER JOIN Persons50 P
			ON 	PSI.mapJobsID 	= 	P.mapJobsID
			AND	PSI.CampusPersonsID = P.CampusPersonsID
		INNER JOIN PersonsCampus PC
			ON 	P.mapJobsID 	= 	PC.mapJobsID
			AND	P.SSN 			= 	PC.SSN
WHERE	P.[mapJobsID] = @intJobsID
AND		PC.[eePersonStatusID] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
	



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem erring record with bad date value(s).'
			WHEN 2 THEN 'Error! There was a problem getting error code information.'
			WHEN 3 THEN 'Error! There was a problem updating error record from BAFFInEmployees table.'
			WHEN 4 THEN 'Error! There was a problem inserting record into mapErrors.'
			WHEN 5 THEN 'Error! There was a problem deleting err records from Persons50.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

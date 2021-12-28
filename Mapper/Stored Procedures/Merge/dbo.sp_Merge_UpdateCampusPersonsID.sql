CREATE PROCEDURE stage.sp_Merge_UpdateCampusPersonsID
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int
								)


AS


/******************************************************************
Purpose :   This stored procedure will update the CampusPersonsID
			in to the xxx50 tables from the Persons50 table
			
			Also update CampusPersonsID from Campus

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala								04/21/2009		TD #3458

History:	
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)
DECLARE @varLogMsg				varchar(200)

DECLARE @varStoredProc			varchar(200)
SET @varStoredProc = 'sp_Merge_UpdateCampusPersonsID'


/******************************************************************
	Mark PersonInfoValueSync Records 
******************************************************************/

SET @varLogMsg = 'Update CampusPersonsID PersonInfoValueSync'

UPDATE	PIV
SET		[CampusPersonsID] 	= 	P.[CampusPersonsID]
FROM	PersonInfoValue50 AS PIV
		INNER JOIN Persons50 P
			ON 	PIV.[mapJobsID]	=	P.[mapJobsID]
			AND PIV.[PersonsID]	= 	P.[PersonsID]
WHERE	PIV.[mapJobsID] 		=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************************
	Mark PersonOrgDateValueSync Records 
******************************************************************/

SET @varLogMsg = 'Update ChangeFlag PersonOrgDateValueSync'

UPDATE	POD
SET		[CampusPersonsID] 	= 	P.[CampusPersonsID]
FROM	PersonOrgDateValue50 AS POD
		INNER JOIN Persons50 P
			ON 	POD.[mapJobsID]	=	P.[mapJobsID]
			AND POD.[PersonsID]	= 	P.[PersonsID]
WHERE	POD.[mapJobsID] 		=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************************
	Mark PersonOrgValueSync Records 
******************************************************************/

SET @varLogMsg = 'Update ChangeFlag PersonOrgValueSync'

UPDATE	POV
SET		[CampusPersonsID] 	= 	P.[CampusPersonsID]
FROM	PersonOrgValue50 AS POV
		INNER JOIN Persons50 P
			ON 	POV.[mapJobsID]	=	P.[mapJobsID]
			AND POV.[PersonsID]	= 	P.[PersonsID]
WHERE	POV.[mapJobsID] 		=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************************
	Mark PersonSalaryValueSync Records 
******************************************************************/

SET @varLogMsg = 'Update ChangeFlag PersonSalaryValueSync'

UPDATE	PSV
SET		[CampusPersonsID] 	= 	P.[CampusPersonsID]
FROM	PersonSalaryValue50 AS PSV
		INNER JOIN Persons50 P
			ON 	PSV.[mapJobsID]	=	P.[mapJobsID]
			AND PSV.[PersonsID]	= 	P.[PersonsID]
WHERE	PSV.[mapJobsID] 		=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************************
	Update Persons50 with MapperID  for Existing Persons
******************************************************************/

SET @varLogMsg = 'Update MapperID in Persons50'

UPDATE	P
SET		[MapperID] 	= 	PC.[MapperID]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus PC
			ON 	PC.[mapJobsID]	=	P.[mapJobsID]
			AND PC.[PersonsID]	= 	P.[CampusPersonsID]
WHERE	P.[mapJobsID] 		=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************************
	Insert new MapperIDs for Inserted records
******************************************************************/
SET @varLogMsg = 'Update MapperID in PersonsSync'

UPDATE P
SET MapperID = NEWID()
FROM	Persons50 AS P
WHERE	P.mapJobsID = @intJobsID
AND		(P.ChangeFlag IN ('I'))

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PersonsSync', 1, -1, @@ERROR

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating Persons Change Flag to U'
			WHEN 2 THEN 'Error There was a Problem Updating Persons Change Flag to I'
			WHEN 3 THEN 'Error There was a Problem Updating PersonInfoValueSync Change Flag'
			WHEN 4 THEN 'Error There was a Problem Updating PersonOrgDateValueSync Change Flag'
			WHEN 5 THEN 'Error There was a Problem Updating PersonOrgValueSync Change Flag'
			WHEN 6 THEN 'Error There was a Problem Updating PersonSalaryValueSync Change Flag'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

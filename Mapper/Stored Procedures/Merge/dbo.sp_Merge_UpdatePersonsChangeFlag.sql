CREATE PROCEDURE stage.sp_Merge_UpdatePersonsChangeFlag
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int,
								@intInsertCount as int OUTPUT,
								@intUpdateCount as int OUTPUT
								)


AS


/******************************************************************
Purpose :   This stored procedure will mark the Change Flag in the
			Persons table so it can be sync'd to campus.
			
			Also update CampusPersonsID from Campus

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala								04/21/2009		TD #3458

History:	Gopala								03/23/2010		TD #3799
												Added logic to Update UserName into Personsxx tables from Campus
												for existing EEs. Otherwise, they will be NULL and updated into 
												Campus that way.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)
DECLARE @varLogMsg				varchar(200)

DECLARE @varStoredProc			varchar(200)
SET @varStoredProc = 'sp_Merge_UpdatePersonsChangeFlag'

/******************************************************************
	Mark Records that will be UPDATED in Campus
******************************************************************/

SET @varLogMsg = 'Update ChangeFlag U Persons'

UPDATE	P
SET		[ChangeFlag] 	= 	'U',
		[CampusPersonsID] = CP.[PersonsID],
		[UserName]		  = CP.[UserName] --TD #3799
FROM	Persons66 AS P
		INNER JOIN PersonsCampus CP
			ON 	P.[mapJobsID]	=	CP.[mapJobsID]
			AND P.[SSN] 		= 	CP.[SSN]
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		(P.[ChangeFlag] 		IN	('S', 'R') -- include R - rehires
OR P.[ChangeFlag] IS NULL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	
UPDATE	P
SET		[ChangeFlag] 	= 	'U',
		[CampusPersonsID] = CP.[PersonsID],
		[UserName]		  = CP.[UserName] --TD #3799
FROM	Persons50 AS P
		INNER JOIN PersonsCampus CP
			ON 	P.[mapJobsID]	=	CP.[mapJobsID]
			AND P.[SSN] 		= 	CP.[SSN]
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		(P.[ChangeFlag] 		IN	('S', 'R')
OR P.[ChangeFlag] IS NULL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

SET		@intUpdateCount 	= 	(SELECT COUNT(*)
FROM	Persons50 AS P
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[ChangeFlag]			=	'U')

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/******************************************************************
	Mark Records that will be INSERTED in Campus
******************************************************************/

SET @varLogMsg = 'Update ChangeFlag I Persons'

UPDATE	P
SET		[ChangeFlag] 	= 	'I'
FROM	Persons66 AS P
		LEFT JOIN PersonsCampus CP
			ON 	P.[mapJobsID]		=	CP.[mapJobsID]
			AND P.[SSN] 			= 	CP.[SSN]
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		CP.[PersonsID] IS NULL
AND		(P.[ChangeFlag] 		IN	('S', 'R')
OR P.[ChangeFlag] IS NULL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

UPDATE	P
SET		[ChangeFlag] 	= 	'I'
FROM	Persons50 AS P
		LEFT JOIN PersonsCampus CP
			ON 	P.[mapJobsID]		=	CP.[mapJobsID]
			AND P.[SSN] 			= 	CP.[SSN]
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		CP.[PersonsID] IS NULL
AND		(P.[ChangeFlag] 		IN	('S', 'R')
OR P.[ChangeFlag] IS NULL)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

SET		@intInsertCount 	= 	(SELECT COUNT(*)
FROM	Persons50 AS P
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[ChangeFlag]			=	'I')

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/******************************************************************
	Mark PersonInfoValueSync Records 
******************************************************************/

SET @varLogMsg = 'Update ChangeFlag PersonInfoValueSync'

UPDATE	PIV
SET		[ChangeFlag] 	= 	'U'
FROM	PersonInfoValue50 AS PIV
		INNER JOIN PersonInfoValueCampus P
			ON 	PIV.[mapJobsID]	=	P.[mapJobsID]
			AND PIV.[CampusPersonsID]	= 	P.[PersonsID]
WHERE	PIV.[mapJobsID] 		=	@intJobsID
AND		(PIV.[ChangeFlag] 		IN	('S', 'R')
OR PIV.[ChangeFlag] IS NULL)

UPDATE	PIV
SET		[ChangeFlag] 	= 	'I'
FROM	PersonInfoValue50 AS PIV
		LEFT JOIN PersonInfoValueCampus P
			ON 	PIV.[mapJobsID]	=	P.[mapJobsID]
			AND PIV.[CampusPersonsID]	= 	P.[PersonsID]
WHERE	PIV.[mapJobsID] 		=	@intJobsID
AND		P.[PersonsID] IS NULL
AND		(PIV.[ChangeFlag] 		IN	('S', 'R')
OR PIV.[ChangeFlag] IS NULL)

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
SET		[ChangeFlag] 	= 	'U'
FROM	PersonOrgDateValue50 AS POD
		INNER JOIN PersonOrgDateValueCampus P
			ON 	POD.[mapJobsID]	=	P.[mapJobsID]
			AND POD.[CampusPersonsID]	= 	P.[PersonsID]
WHERE	POD.[mapJobsID] 		=	@intJobsID
AND		(POD.[ChangeFlag] 		IN	('S', 'R')
OR POD.[ChangeFlag] IS NULL)

UPDATE	POD
SET		[ChangeFlag] 	= 	'I'
FROM	PersonOrgDateValue50 AS POD
		LEFT JOIN PersonOrgDateValueCampus P
			ON 	POD.[mapJobsID]	=	P.[mapJobsID]
			AND POD.[CampusPersonsID]	= 	P.[PersonsID]
WHERE	POD.[mapJobsID] 		=	@intJobsID
AND		P.[PersonsID] IS NULL
AND		(POD.[ChangeFlag] 		IN	('S', 'R')
OR POD.[ChangeFlag] IS NULL)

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
SET		[ChangeFlag] 	= 	'U'
FROM	PersonOrgValue50 AS POV
		INNER JOIN PersonOrgValueCampus P
			ON 	POV.[mapJobsID]	=	P.[mapJobsID]
			AND POV.[CampusPersonsID]	= 	P.[PersonsID]
WHERE	POV.[mapJobsID] 		=	@intJobsID
AND		(POV.[ChangeFlag] 		IN	('S', 'R')
OR POV.[ChangeFlag] IS NULL)

UPDATE	POV
SET		[ChangeFlag] 	= 	'I'
FROM	PersonOrgValue50 AS POV
		LEFT JOIN PersonOrgValueCampus P
			ON 	POV.[mapJobsID]	=	P.[mapJobsID]
			AND POV.[CampusPersonsID]	= 	P.[PersonsID]
WHERE	POV.[mapJobsID] 		=	@intJobsID
AND		P.[PersonsID] IS NULL
AND		(POV.[ChangeFlag] 		IN	('S', 'R')
OR POV.[ChangeFlag] IS NULL)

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
SET		[ChangeFlag] 	= 	'U'
FROM	PersonSalaryValue50 AS PSV
		INNER JOIN PersonSalaryValueCampus P
			ON 	PSV.[mapJobsID]	=	P.[mapJobsID]
			AND PSV.[CampusPersonsID]	= 	P.[PersonsID]
WHERE	PSV.[mapJobsID] 		=	@intJobsID
AND		(PSV.[ChangeFlag] 		IN	('S', 'R')
OR PSV.[ChangeFlag] IS NULL)

UPDATE	PSV
SET		[ChangeFlag] 	= 	'I'
FROM	PersonSalaryValue50 AS PSV
		LEFT JOIN PersonSalaryValueCampus P
			ON 	PSV.[mapJobsID]	=	P.[mapJobsID]
			AND PSV.[CampusPersonsID]	= 	P.[PersonsID]
WHERE	PSV.[mapJobsID] 		=	@intJobsID
AND		P.[PersonsID] IS NULL
AND		(PSV.[ChangeFlag] 		IN	('S', 'R')
OR PSV.[ChangeFlag] IS NULL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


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

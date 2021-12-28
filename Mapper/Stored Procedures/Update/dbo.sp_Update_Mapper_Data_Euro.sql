CREATE PROCEDURE stage.sp_Update_Mapper_Data_Euro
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

Authors	:	Thuy Bui		10/21/2004

History:	Thuy Bui		10/21/2004		Created
											Details:  Adding logic for termination dates.   
											If a person with person status = termination and with a termination date 
											already in the database comes in on an H01 file with a new termination date, 
											then do not update their termination date.  Keep the termination date that 
											is already in the database.  Please error them out and have them put on the
											error report.

		Richard W Collins	12/14/2004		Modified		
											Per TD#2525:
											Location Changes: If personstatus = Acitve (14) and there is a location change, 
											then do not load, error out and list on error report.	
Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Euro 45, 407
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varErrorType 			char(1)
DECLARE	@intInternalReview 		int
DECLARE	@intExternalReview 		int
DECLARE @intmapErrorCodesID 	int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 				varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 45
	SET @intJobsID 				= 407
*/

--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'euro_termination_date_is_different'

SET @varErrorType 		= 	ISNULL(@varErrorType, 		ISNULL(@cErrorTypeDflt, 		''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, 	ISNULL(@iInternalReviewDflt, 	''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, 	ISNULL(@iExternalReviewDflt, 	''))


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


-- Err Persons50 record
UPDATE	P
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC 	ON 	PC.[mapJobsID]			=	P.[mapJobsID]
										AND	PC.[SSN]				=	P.[SSN]
										AND	PC.[eePersonStatusID]	=	P.[eePersonStatusID]
										AND	CAST(PC.[TerminationDate] AS datetime)	!=	CAST(P.[TerminationDate] AS datetime)	
WHERE	P.[mapJobsID]			= 	@intJobsID
AND		P.[eePersonStatusID]	=	1								-- Termination


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


-- Err BAFFInEmployees record
UPDATE	E
SET		[ErrorFlag] = @intmapErrorCodesID
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC 	ON 	PC.[mapJobsID]			=	P.[mapJobsID]
										AND	PC.[SSN]				=	P.[SSN]
										AND	PC.[eePersonStatusID]	=	P.[eePersonStatusID]
										AND	CAST(PC.[TerminationDate] AS datetime)	!=	CAST(P.[TerminationDate] AS datetime)	
		INNER JOIN BAFFInEmployees AS E	ON 	E.[mapJobsID]			=	P.[mapJobsID]
										AND	E.[SSN]					=	P.[SSN]
WHERE	P.[mapJobsID]			= 	@intJobsID
AND		P.[eePersonStatusID]	=	1								-- Termination


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


-- Insert error records into mapErrors 
INSERT INTO mapErrors  

SELECT 	@intJobsID, 
		@intmapErrorCodesID, 
		E.[RecordID], 
		'TerminationDate', 
		'BAFFInEmployees', 
		Null, 
		'E', 
		0, 
		1  
FROM	BAFFInEmployees AS E
WHERE 	[mapJobsID] = @intJobsID
AND		[ErrorFlag] = @intmapErrorCodesID
    

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END


/*****************************************************************************************************
  Error Logging for location date change
*****************************************************************************************************/

SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'euro_location_id_is_different'

SET @varErrorType 		= 	ISNULL(@varErrorType, 		ISNULL(@cErrorTypeDflt, 		''))
SET @intInternalReview 	= 	ISNULL(@intInternalReview, 	ISNULL(@iInternalReviewDflt, 	''))
SET @intExternalReview 	= 	ISNULL(@intExternalReview, 	ISNULL(@iExternalReviewDflt, 	''))


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END


-- Err Persons50 record where personsStatus is active and there is a location change
UPDATE	P
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC 	ON 	PC.[mapJobsID]			=	P.[mapJobsID]
										AND	PC.[SSN]				=	P.[SSN]
									--	AND	PC.[eePersonStatusID]	=	P.[eePersonStatusID]
										AND	PC.[EmployersLocationID]	!=	P.[EmployersLocationID]
WHERE	P.[mapJobsID]			= 	@intJobsID
AND		P.[eePersonStatusID]	=	14								-- Active


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END

-- Err BAFFInEmployees record where personsStatus is active and there is a location change
UPDATE	E
SET		[ErrorFlag] = @intmapErrorCodesID
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC 	ON 	PC.[mapJobsID]			=	P.[mapJobsID]
										AND	PC.[SSN]				=	P.[SSN]
									--	AND	PC.[eePersonStatusID]	=	P.[eePersonStatusID]
										AND	PC.[EmployersLocationID]	!=	P.[EmployersLocationID]
	
		INNER JOIN BAFFInEmployees AS E	ON 	E.[mapJobsID]			=	P.[mapJobsID]
										AND	E.[SSN]					=	P.[SSN]
WHERE	P.[mapJobsID]			= 	@intJobsID
AND		P.[eePersonStatusID]	=	14								-- Active


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END


-- Insert error records into mapErrors 
INSERT INTO mapErrors  

SELECT 	@intJobsID, 
		@intmapErrorCodesID, 
		E.[RecordID], 
		'EmployersLocationName', 
		'BAFFInEmployees', 
		Null, 
		'E', 
		0, 
		1  
FROM	BAFFInEmployees AS E
WHERE 	[mapJobsID] = @intJobsID
AND		[ErrorFlag] = @intmapErrorCodesID
    

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END




RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a Problem retrieving error information for euro_termination_date_is_different error.'
			WHEN 2 THEN 'Error! There was a Problem updating Persons50 table.'
			WHEN 3 THEN 'Error! There was a Problem updating BAFFInEmployees table.'
			WHEN 4 THEN 'Error! There was a Problem inserting into mapErrors table.'
			WHEN 5 THEN 'Error! There was a Problem retrieving error information for euro_location_id_is_different error.'
			WHEN 6 THEN 'Error! There was a Problem updating Persons50 table for active employee with location change.'
			WHEN 7 THEN 'Error! There was a Problem updating BAFFInEmployees table for active employee with location change.'
			WHEN 8 THEN 'Error! There was a Problem inserting into mapErrors table for active employee with location change.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

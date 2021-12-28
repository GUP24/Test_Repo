CREATE PROCEDURE stage.[sp_ec_InBound_Check_PersonStatus_NEW] 
	(
		@intEmployersID 			int,
		@intJobsID 					int
	)
	
AS

/******************************************************************
Purpose :   This Proc will process most of the information for Euro BeniSource COBRA pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		??/??/????

History:	Christopher Richards 		12/14/2003		Created
			Thuy Bui					01/27/2004		Cannot change person status from 1 (termination) to 4 (LOA)
			Thuy Bui					02/24/2005		Moved the code from calling inside BASyncData50.DLL
														for each record out to here to do edit check for the entire feed
			Richard Collins				08/05/2005		Fixed bug on PersonStatus_LeaveofAbsenceReturnDate_Is_Null -- should have been
														set to PersonStatus_LOAReturnDate_Is_Null per TD #4426
			Richard Collins				06/16/2006		TD #1379 (BAEDI) AND ITG #38250
			Addressed bug with error on 
*******************************************************************/

SET NOCOUNT ON

DECLARE @intMapErrorCodesID 		int
DECLARE @iErrNo 					int
DECLARE @intInternalReviewDefault	int
DECLARE @intExternalReviewDefault	int

DECLARE @chrErrorTypeDefault		char(1)
DECLARE @varSelect 					varchar(8000)
DECLARE @vcMsg 						varchar(1000)

DECLARE	@intReturn					int


DECLARE	@varTableName 				varchar(50)



SET	@varTableName = 'BAFFInEmployees'

DECLARE	@RetVal						int


--/****************************************
--		OLD STATUS = Active
--		PersonStatus_Active_Term
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_Term',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'TerminationDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	=	14
--										AND	PM.[eePersonStatusID]	IN 	(1, 6, 5, 13, 15, 16)
--										AND	(
--												PM.[TerminationDate]	IS	NULL	OR
--												(
--													PM.[TerminationDate]	IS	NOT NULL	AND
--													CAST(PM.[TerminationDate] AS datetime)	< CAST(PM.[HireDate] AS datetime)
--												)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS = Active
--		PersonStatus_Active_Retire
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_Retire',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'RetirementDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	=	14
--										AND	PM.[eePersonStatusID]	IN 	(3, 9)
--										AND	(
--												PM.[RetirementDate]	IS	NULL	OR
--												(
--													PM.[RetirementDate]	IS	NOT NULL	AND
--													CAST(PM.[RetirementDate] AS datetime)	< CAST(PM.[HireDate] AS datetime)
--												)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS = Active
--		PersonStatus_Active_LOA
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LOA',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'LeaveOfAbsenceDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	=	14
--										AND	PM.[eePersonStatusID]	IN 	(10, 4)
--										AND	(
--												PM.[LeaveOfAbsenceDate]	IS	NULL	OR
--												(
--													PM.[LeaveOfAbsenceDate]	IS	NOT NULL	AND
--													CAST(PM.[LeaveOfAbsenceDate] AS datetime)	< CAST(PM.[HireDate] AS datetime)
--												)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS = Active
--		PersonStatus_Active_Death
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_Death',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'DeathDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	=	14
--										AND	PM.[eePersonStatusID]	= 	2
--										AND	(
--												PM.[DeathDate]	IS	NULL	OR
--												(
--													PM.[DeathDate]	IS	NOT NULL	AND
--													CAST(PM.[DeathDate] AS datetime)	< CAST(PM.[HireDate] AS datetime)
--												)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_LTDDateNull
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_LTDDateNull',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'LTDDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	PM.[LTDDate]			IS	NULL
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_LTDGTToday
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_LTDGTToday',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'LTDDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	(
												PM.[LTDDate]	IS	NOT NULL	AND
												CAST(PM.[LTDDate] AS datetime)	> GETDATE()
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_LTDLTHD
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_LTDLTHD',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'HireDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	(
												PM.[LTDDate]	IS	NOT NULL	AND
												CAST(PM.[LTDDate] AS datetime)	< CAST(PM.[HireDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_LTDRDLTLTD
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_LTDRDLTLTD',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'LTDReturnDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	(
												PM.[LTDDate]		IS	NOT NULL	AND
												PM.[LTDReturnDate]	IS	NOT NULL	AND
												CAST(PM.[LTDReturnDate] AS datetime)	< CAST(PM.[LTDDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_RDChanged
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_RDChanged',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'RetirementDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	(
												PC.[RetirementDate]	IS	NOT NULL	AND
												PM.[RetirementDate]	IS	NOT NULL	AND
												CAST(PC.[RetirementDate] AS datetime)	!= CAST(PM.[RetirementDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_DDNotNull
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_DDNotNull',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'DeathDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	PM.[DeathDate]			IS	NOT NULL
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_TDChanged
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_TDChanged',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'TerminationDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	(
												PC.[TerminationDate]	IS	NOT NULL	AND
												PM.[TerminationDate]	IS	NOT NULL	AND
												CAST(PC.[TerminationDate] AS datetime)	!= CAST(PM.[TerminationDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_HDChanged
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_HDChanged',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'HireDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	(
												PC.[HireDate]	IS	NOT NULL	AND
												PM.[HireDate]	IS	NOT NULL	AND
												CAST(PC.[HireDate] AS datetime)	!= CAST(PM.[HireDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_LOAChanged
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_LOAChanged',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'LeaveOfAbsenceDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	(
												PC.[LeaveOfAbsenceDate]	IS	NOT NULL	AND
												PM.[LeaveOfAbsenceDate]	IS	NOT NULL	AND
												CAST(PC.[LeaveOfAbsenceDate] AS datetime)	!= CAST(PM.[LeaveOfAbsenceDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = Active
		PersonStatus_Active_LTD_LOARDChanged
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Active_LTD_LOARDChanged',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'LeaveofAbsenceReturnDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	=	14
										AND	PM.[eePersonStatusID]	= 	17
										AND	(
												PC.[LeaveofAbsenceReturnDate]	IS	NOT NULL	AND
												PM.[LeaveofAbsenceReturnDate]	IS	NOT NULL	AND
												CAST(PC.[LeaveofAbsenceReturnDate] AS datetime)	!= CAST(PM.[LeaveofAbsenceReturnDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS = TERMINATED, LAYOFF, term w/ pay
--		PersonStatus_Term_Active 1
--		TerminationDate
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Term_Active',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'TerminationDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	IN	(1, 5, 6, 13, 15, 16)
--										AND	PM.[eePersonStatusID]	= 	14
--										AND	PM.[TerminationDate]	IS	NOT NULL
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS = TERMINATED, LAYOFF, term w/ pay
--		PersonStatus_Term_Active 2
--		HireDate
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Term_Active_Hire',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'HireDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	IN	(1, 5, 6, 13, 15, 16)
--										AND	PM.[eePersonStatusID]	= 	14
--										AND	(
--												PC.[HireDate]	IS	NOT NULL	AND
--												PM.[HireDate]	IS	NOT NULL	AND
--												CAST(PM.[HireDate] AS datetime)	< CAST(PC.[HireDate] AS datetime)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = TERMINATED, LAYOFF, term w/ pay
		PersonStatus_Term_Active 3
		HireDate
****************************************/
INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'HireDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	IN	(1, 5, 6, 13, 15, 16)
										AND	PM.[eePersonStatusID]	= 	14
										AND	(
												PM.[HireDate]			IS	NOT NULL	AND
												PM.[TerminationDate]	IS	NOT NULL	AND
												CAST(PM.[HireDate] AS datetime)	!= CAST(PC.[HireDate] AS datetime) AND
												CAST(PM.[HireDate] AS datetime)	< CAST(PC.[TerminationDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = TERMINATED, LAYOFF, term w/ pay
		PersonStatus_Term_Active 4
		LeaveOfAbsenceDate
****************************************/
INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'LeaveOfAbsenceDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	IN	(1, 5, 6, 13, 15, 16)
										AND	PM.[eePersonStatusID]	= 	14
										AND	(
												PC.[LeaveOfAbsenceDate]	IS	NOT NULL	AND
												PM.[LeaveOfAbsenceDate]	IS	NOT NULL	AND
												CAST(PM.[LeaveOfAbsenceDate] AS datetime)	!= CAST(PC.[LeaveOfAbsenceDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = TERMINATED, LAYOFF, term w/ pay
		PersonStatus_Term_Active 5
		LeaveofAbsenceReturnDate
****************************************/
INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'LeaveOfAbsenceDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	IN	(1, 5, 6, 13, 15, 16)
										AND	PM.[eePersonStatusID]	= 	14
										AND	(
												PC.[LeaveofAbsenceReturnDate]	IS	NOT NULL	AND
												PM.[LeaveofAbsenceReturnDate]	IS	NOT NULL	AND
												CAST(PM.[LeaveofAbsenceReturnDate] AS datetime)	!= CAST(PC.[LeaveofAbsenceReturnDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = TERMINATED, LAYOFF, term w/ pay
		PersonStatus_Term_Active 6
		RetirementDate
****************************************/
INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'RetirementDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	IN	(1, 5, 6, 13, 15, 16)
										AND	PM.[eePersonStatusID]	= 	14
										AND	(
												PC.[RetirementDate]	IS	NOT NULL	AND
												PM.[RetirementDate]	IS	NOT NULL	AND
												CAST(PM.[RetirementDate] AS datetime)	!= CAST(PC.[RetirementDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS = TERMINATED, LAYOFF, term w/ pay
		PersonStatus_Term_Active 7
		RetirementDate
****************************************/
INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'DeathDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	IN	(1, 5, 6, 13, 15, 16)
										AND	PM.[eePersonStatusID]	= 	14
										AND	PC.[DeathDate]			IS	NOT NULL
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS = TERMINATED, LAYOFF, term w/ pay
--		PersonStatus_Term_LOA
--		PersonStatusID
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Term_LOA',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'TerminationDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	=	1
--										AND	PM.[eePersonStatusID]	IN 	(4, 10, 18)
--										AND	PM.[TerminationDate]	IS	NOT NULL
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS - LEAVE OF ABSCENCE
--		PersonStatus_LOA_Term
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_LOA_Term',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'TerminationDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	IN 	(4, 10, 19, 20)
--										AND	PM.[eePersonStatusID]	IN 	(1, 5, 6, 13, 15)
--										AND	(
--												PM.[TerminationDate]	IS	NULL	OR
--												CAST(PM.[TerminationDate] AS datetime)	< CAST(PC.[LeaveofAbsenceDate] AS datetime)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS - LEAVE OF ABSCENCE
--		PersonStatus_LOA_Death
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_LOA_Death',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'DeathDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	IN 	(4, 10, 19, 20)
--										AND	PM.[eePersonStatusID]	= 	2
--										AND	(
--												PM.[DeathDate]	IS	NULL	OR
--												CAST(PM.[DeathDate] AS datetime)	< CAST(PC.[LeaveofAbsenceDate] AS datetime)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS - LEAVE OF ABSCENCE
--		PersonStatus_LOA_Retire
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_LOA_Retire',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'RetirementDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	IN 	(4, 10, 19, 20)
--										AND	PM.[eePersonStatusID]	IN 	(3, 9)
--										AND	(
--												PM.[RetirementDate]	IS	NULL	OR
--												CAST(PM.[RetirementDate] AS datetime)	< CAST(PC.[LeaveofAbsenceDate] AS datetime)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS - LEAVE OF ABSCENCE
--		PersonStatus_LeaveofAbsenceReturnDate_Is_Null
		
--****************************************/
----Get the MapErrorCode Info

--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_LOAReturnDate_Is_Null',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'LeaveOfAbsenceReturnDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	IN 	(4, 10, 19, 20)
--										AND	PM.[eePersonStatusID]	= 	14
--										AND	PM.[LeaveOfAbsenceReturnDate]	IS	NULL
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS - LEAVE OF ABSCENCE
--		PersonStatus_LOA_Active
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_LOA_Active',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'LeaveOfAbsenceReturnDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	IN 	(4, 10, 19, 20)
--										AND	PM.[eePersonStatusID]	=	14
--										AND	(
--												PM.[LeaveOfAbsenceReturnDate] 	IS NOT NULL AND
--												PM.[LeaveOfAbsenceDate] 		IS NOT NULL AND
--												CAST(PM.[LeaveOfAbsenceReturnDate] AS datetime)	< CAST(PM.[LeaveOfAbsenceDate] AS datetime)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS - LEAVE OF ABSCENCE
		PersonStatus_LOA_Active
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_LOA_Active',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'LeaveOfAbsenceReturnDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	IN 	(4, 10, 19, 20)
										AND	PM.[eePersonStatusID]	=	14
										AND	(
												PM.[LeaveOfAbsenceReturnDate] 	IS NOT NULL AND
												PC.[LeaveOfAbsenceDate] 		IS NOT NULL AND
												CAST(PM.[LeaveOfAbsenceReturnDate] AS datetime)	< CAST(PC.[LeaveOfAbsenceDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


--/****************************************
--		OLD STATUS - RETIRED
--		PersonStatus_Retire_Active
--****************************************/
----Get the MapErrorCode Info
--EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Retire_Active',
--												@intMapErrorCodesID			OUTPUT,
--												@chrErrorTypeDefault		OUTPUT,
--												@intInternalReviewDefault	OUTPUT,
--												@intExternalReviewDefault	OUTPUT


--INSERT INTO mapErrors
--	(
--		mapJobsID,
--		mapErrorCodesID,
--		RecordID,
--		ColumnName,
--		TableName,
--		CampusData,
--		ErrorType,
--		InternalReview,
--		ExternalReview
--	)
--SELECT
--		@intJobsID,
--		@intMapErrorCodesID,
--		E.[RecordID],
--		'HireDate',
--		@varTableName,
--		NULL,
--		@chrErrorTypeDefault,
--		@intInternalReviewDefault,
--		@intExternalReviewDefault
--FROM	Persons50 AS PM
--		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
--										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
--										AND	PC.[eePersonStatusID]	IN 	(3, 9)
--										AND	PM.[eePersonStatusID]	= 	14
--										AND	(
--												PM.[HireDate]	IS	NULL	OR
--												CAST(PM.[HireDate] AS datetime)	< CAST(PC.[RetirementDate] AS datetime)
--											)
--		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
--										AND	E.[SSN]					=	PM.[SSN]
--WHERE	PM.[mapJobsID]	=	@intJobsID


/****************************************
		OLD STATUS - RETIRED
		PersonStatus_Retire_Death
****************************************/
--Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'PersonStatus_Retire_Death',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


INSERT INTO mapErrors
	(
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
	)
SELECT
		@intJobsID,
		@intMapErrorCodesID,
		E.[RecordID],
		'DeathDate',
		@varTableName,
		NULL,
		@chrErrorTypeDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]			=	PM.[mapJobsID]
										AND	PC.[PersonsID]			=	ISNULL(PM.[CampusPersonsID], 0)
										AND	PC.[eePersonStatusID]	IN 	(3, 9)
										AND	PM.[eePersonStatusID]	= 	2
										AND	(
												PM.[DeathDate]	IS	NULL	OR
												CAST(PM.[DeathDate] AS datetime)	< CAST(PC.[RetirementDate] AS datetime)
											)
		INNER JOIN BAFFInEmployees AS E	ON	E.[mapJobsID]			=	PM.[mapJobsID]
										AND	E.[SSN]					=	PM.[SSN]
WHERE	PM.[mapJobsID]	=	@intJobsID


UPDATE	e
SET		[ErrorFlag] = me.[mapErrorCodesID]
FROM	BAFFInEmployees AS e
		INNER JOIN mapErrors AS me	ON	me.[mapJobsID]	=	e.[mapJobsID]
									AND	me.[TableName]	=	'BAFFInEmployees'
									AND	me.[RecordID]	=	e.[RecordID]
WHERE	e.[mapJobsID]	=	@intJobsID
AND		(
			e.[ErrorFlag]	IS	NULL 	OR
			e.[ErrorFlag]	=	0
		)


-- Persons
UPDATE	P
SET		[ChangeFlag] = 'E'
FROM	BAFFInEmployees AS e
		INNER JOIN mapErrors AS me	ON	me.[mapJobsID]			=	e.[mapJobsID]
									AND	me.[TableName]			=	'BAFFInEmployees'
									AND	me.[RecordID]			=	e.[RecordID]
									AND	me.[mapErrorCodesID]	=	e.[ErrorFlag]
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]			=	e.[mapJobsID]
									AND	P.[SSN]					=	e.[SSN]
WHERE	e.[mapJobsID]	=	@intJobsID


--	Get the MapErrorCode Info
EXEC @intReturn = sp_map_GetMapErrorCodeInfo 	'EM_Error_Cascaded_to_Other',
												@intMapErrorCodesID			OUTPUT,
												@chrErrorTypeDefault		OUTPUT,
												@intInternalReviewDefault	OUTPUT,
												@intExternalReviewDefault	OUTPUT


-- 	Cascade Errors from EM down to Other table (if other table records aren't already errored out)
-- 	PersonAdditionalInfo50
UPDATE	PAI
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P	
		INNER JOIN PersonAdditionalInfo50 AS PAI	ON	PAI.[mapJobsID]		=	P.[mapJobsID]
													AND	PAI.[PersonsID]		=	P.[PersonsID]
													AND	ISNULL(PAI.[ChangeFlag], '')	!=	'E'
													AND	P.[ChangeFlag]		=	'E'
WHERE	PAI.[mapJobsID]	=	@intJobsID


-- 	DataInBAFFEmployeeAdditionalInformation
UPDATE	BAI
SET		[ErrorFlag] = @intMapErrorCodesID
FROM	DataInBAFFEmployeeAdditionalInformation AS BAI
		INNER JOIN PersonAdditionalInfo50 AS PAI	ON	PAI.[mapJobsID]		=	BAI.[mapJobsID]
													AND	PAI.[PersonsID]		=	BAI.[PersonsID]
													AND	ISNULL(PAI.[ChangeFlag], '')	=	'E'
WHERE	BAI.[mapJobsID] = @intJobsID
AND 	BAI.[ErrorFlag] IS NOT NULL


--	mapErrors
INSERT INTO mapErrors
		(	
		mapJobsID,
		mapErrorCodesID,
		RecordID,
		ColumnName,
		TableName,
		CampusData,
		ErrorType,
		InternalReview,
		ExternalReview
		)
SELECT 	
		@intJobsID, 
		@intMapErrorCodesID, 
		DAI.[RecordID],
		'RecordID',
		'DataInBAFFEmployeeAdditionalInformation',
		NULL, 
		@intInternalReviewDefault,
		@intInternalReviewDefault,
		@intExternalReviewDefault
FROM 	DataInBAFFEmployeeAdditionalInformation AS DAI
WHERE	DAI.[ErrorFlag] = @intMapErrorCodesID


-- PersonInfoValue50
UPDATE	PIV
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P	
		INNER JOIN PersonInfoValue50 AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
											AND	PIV.[PersonsID]		=	P.[PersonsID]
											AND	ISNULL(PIV.[ChangeFlag], '')	!=	'E'
											AND	P.[ChangeFlag]		=	'E'
													
WHERE	PIV.[mapJobsID]	=	@intJobsID


-- PersonOrgDateValue50
UPDATE	PODV
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P	
		INNER JOIN PersonOrgDateValue50 AS PODV	ON	PODV.[mapJobsID]		=	P.[mapJobsID]
												AND	PODV.[PersonsID]		=	P.[PersonsID]
												AND	ISNULL(PODV.[ChangeFlag], '')	!=	'E'
												AND	P.[ChangeFlag]		=	'E'
													
WHERE	PODV.[mapJobsID]	=	@intJobsID


-- PersonOrgValue50
UPDATE	POV
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P	
		INNER JOIN PersonOrgValue50 AS POV	ON	POV.[mapJobsID]		=	P.[mapJobsID]
											AND	POV.[PersonsID]		=	P.[PersonsID]
											AND	ISNULL(POV.[ChangeFlag], '')	!=	'E'
											AND	P.[ChangeFlag]		=	'E'
													
WHERE	POV.[mapJobsID]	=	@intJobsID


-- PersonSalaryValue50
UPDATE	PSV
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P	
		INNER JOIN PersonSalaryValue50 AS PSV	ON	PSV.[mapJobsID]		=	P.[mapJobsID]
												AND	PSV.[PersonsID]		=	P.[PersonsID]
												AND	ISNULL(PSV.[ChangeFlag], '')	!=	'E'
												AND	P.[ChangeFlag]		=	'E'
													
WHERE	PSV.[mapJobsID]	=	@intJobsID


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_InBound_Check_PersonStatus_NEW :: Problem Determining PersonStatus'

			WHEN 2 THEN 'sp_ec_InBound_Check_PersonStatus_NEW :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

dba.stagetodbo
go

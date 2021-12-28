CREATE PROCEDURE stage.sp_Update_Mapper_Data_Precept_Epicor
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

Authors	:	Thuy Bui			Created		09/22/2004

History:	Thuy Bui			Created		09/22/2004
								If the AddressChangeDate is not on the file and there are no address changes, 
								then do not update the AddressChangeDate field.
								If the AddressChangeDate is not on the file and there are address changes, 
								then update the AddressChangeDate field with the file load date.
								If the LocationChangeDate is not on the file and there is no locations change, 
								then do not update the LocationChangeDate field.
								If the LocationChangeDate is not on the file and there is a location change, 
								then error out and display on error report.
								If an AddressChangeDate and LocationChangeDate are not on the file and the person 
								is a new hire, then set AddressChangeDate and LocationChangeDate to Hire Date.
							
			Richard Collins		Modified	05/16/2005
								Added Error cascade to other records if Demographic data is errored out.  TD #3945	
							

Notes:		

Sample:

exec 		sp_Update_Mapper_Data_Precept_Epicor 61, 492
*******************************************************************/

SET NOCOUNT ON
DECLARE @intMapErrorCodesID 		int
DECLARE	@intReturn					int
DECLARE @chrErrorTypeDefault		char(1)
DECLARE @varSelect 					varchar(8000)
DECLARE @vcMsg 						varchar(1000)
DECLARE @iErrNo 					int
DECLARE @intInternalReviewDefault	int
DECLARE @intExternalReviewDefault	int
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 61
	SET @intJobsID 				= 492
*/

/******************************************************************
		If the AddressChangeDate is not on the file and there are no address changes, 
		then do not update the AddressChangeDate field.
*******************************************************************/
UPDATE	PM
SET		[AddressChangeDate] = PC.[AddressChangeDate]
FROM	Persons50 AS PM
		INNER JOIN ArchiveBAFFInEmployees 	AS AE 	ON	AE.[mapJobsID]			=	PM.[mapJobsID]
													AND	AE.[SSN]				=	PM.[SSN]
													AND	AE.[AddressChangeDate]	IS NULL
		INNER JOIN PersonsCampus 			AS PC	ON 	PC.[mapJobsID]			= 	PM.[mapJobsID]
													AND PC.[PersonsID]			= 	PM.[CampusPersonsID]
													AND PC.[SSN]				= 	PM.[SSN]
													AND PC.[Address]			= 	PM.[Address]
													AND PC.[Address2]			= 	PM.[Address2]
													AND PC.[City]				= 	PM.[City]
													AND PC.[State]				= 	PM.[State]
													AND PC.[Zip]				= 	PM.[Zip]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		If the AddressChangeDate is not on the file and there are address changes, 
		then update the AddressChangeDate field with the file load date.
*******************************************************************/
UPDATE	PM
SET		[AddressChangeDate] = CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS PM
		INNER JOIN ArchiveBAFFInEmployees 	AS AE 	ON	AE.[mapJobsID]			=	PM.[mapJobsID]
													AND	AE.[SSN]				=	PM.[SSN]
													AND	AE.[AddressChangeDate]	IS NULL
		INNER JOIN PersonsCampus 			AS PC	ON 	PC.[mapJobsID]			= 	PM.[mapJobsID]
													AND PC.[PersonsID]			= 	PM.[CampusPersonsID]
													AND PC.[SSN]				= 	PM.[SSN]
													AND (
															PC.[Address]		!= 	PM.[Address]
															OR 	PC.[Address2]	!= 	PM.[Address2]
															OR 	PC.[City]		!= 	PM.[City]
															OR 	PC.[State]		!= 	PM.[State]
															OR 	PC.[Zip]		!= 	PM.[Zip]
														)
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		If the LocationChangeDate is not on the file and there is no locations change, 
		then do not update the LocationChangeDate field.
*******************************************************************/
UPDATE	PM
SET		[LocationChangeDate] = PC.[LocationChangeDate]
FROM	Persons50 AS PM
		INNER JOIN ArchiveBAFFInEmployees 	AS AE 	ON	AE.[mapJobsID]				=	PM.[mapJobsID]
													AND	AE.[SSN]					=	PM.[SSN]
													AND	AE.[LocationChangeDate]		IS NULL
		INNER JOIN PersonsCampus 			AS PC	ON 	PC.[mapJobsID]				= 	PM.[mapJobsID]
													AND PC.[PersonsID]				= 	PM.[CampusPersonsID]
													AND PC.[EmployersLocationID]	= 	PM.[EmployersLocationID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		If the LocationChangeDate is not on the file and there is a location change, 
		then error out and display on error report.
*******************************************************************/
UPDATE	PM
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS PM
		INNER JOIN ArchiveBAFFInEmployees 	AS AE 	ON	AE.[mapJobsID]				=	PM.[mapJobsID]
													AND	AE.[SSN]					=	PM.[SSN]
													AND	AE.[LocationChangeDate]		IS NULL
		INNER JOIN PersonsCampus 			AS PC	ON 	PC.[mapJobsID]				= 	PM.[mapJobsID]
													AND PC.[PersonsID]				= 	PM.[CampusPersonsID]
													AND PC.[EmployersLocationID]	!= 	PM.[EmployersLocationID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL


/************************************************************
		Err out record in the BAFFInEmployees table
************************************************************/
DECLARE	@i_mapErrorCodesID	int
DECLARE	@c_ErrorType		char(1)
DECLARE	@i_InternalReview	int
DECLARE	@i_ExternalReview	int

SELECT	@i_mapErrorCodesID 	= 	[mapErrorCodesID],
		@c_ErrorType 		= 	[ErrorTypeDefault],
		@i_InternalReview 	= 	[InternalReviewDefault],
		@i_ExternalReview 	= 	[ExternalReviewDefault]
FROM	mapErrorCodes
WHERE	[mapJobsID] = @intJobsID
AND		[StoredProcedure] = 'sp_Update_Mapper_Data_Precept_Epicor'


UPDATE	E
SET		[ErrorFlag] = @i_mapErrorCodesID
FROM	Persons50 AS PM
		INNER JOIN BAFFInEmployees 			AS E 	ON	E.[mapJobsID]				=	PM.[mapJobsID]
													AND	E.[SSN]						=	PM.[SSN]
		INNER JOIN ArchiveBAFFInEmployees 	AS AE 	ON	AE.[mapJobsID]				=	PM.[mapJobsID]
													AND	AE.[SSN]					=	PM.[SSN]
													AND	AE.[LocationChangeDate]		IS NULL
		INNER JOIN PersonsCampus 			AS PC	ON 	PC.[mapJobsID]				= 	PM.[mapJobsID]
													AND PC.[PersonsID]				= 	PM.[CampusPersonsID]
													AND PC.[EmployersLocationID]	!= 	PM.[EmployersLocationID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL


/************************************************************
		Insert record into the mapErrors table
************************************************************/
INSERT	INTO mapErrors(
		[mapJobsID],
		[mapErrorCodesID],
		[RecordID],
		[ColumnName],
		[TableName],
		[CampusData],
		[ErrorType],
		[InternalReview],
		[ExternalReview]
		)
		(
		SELECT 
				@intJobsID,                                                    -- [mapJobsID]
				@i_mapErrorCodesID,                                              -- [mapErrorCodesID]
				E.[RecordID],                                                     -- [RecordID]
				'LocationChangeDate',                                                   -- [ColumnName]
				'BAFFInEmployees',                                                    -- [TableName]
				NULL,                                                   -- [CampusData]
				@c_ErrorType,                                                    -- [ErrorType]
				@i_InternalReview,                                               -- [InternalReview]
				@i_ExternalReview                                               -- [ExternalReview]
		FROM	Persons50 AS PM
				INNER JOIN BAFFInEmployees 			AS E 	ON	E.[mapJobsID]				=	PM.[mapJobsID]
															AND	E.[SSN]						=	PM.[SSN]
				INNER JOIN ArchiveBAFFInEmployees 	AS AE 	ON	AE.[mapJobsID]				=	PM.[mapJobsID]
															AND	AE.[SSN]					=	PM.[SSN]
															AND	AE.[LocationChangeDate]		IS NULL
				INNER JOIN PersonsCampus 			AS PC	ON 	PC.[mapJobsID]				= 	PM.[mapJobsID]
															AND PC.[PersonsID]				= 	PM.[CampusPersonsID]
															AND PC.[EmployersLocationID]	!= 	PM.[EmployersLocationID]
		WHERE	PM.[mapJobsID] = @intJobsID
		AND		PM.[CampusPersonsID] IS NOT NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/******************************************************************
		If an AddressChangeDate and LocationChangeDate are not on the file and the person 
		is a new hire, then set AddressChangeDate and LocationChangeDate to Hire Date.
*******************************************************************/
UPDATE	PM
SET		[AddressChangeDate] 	= 	PM.[HireDate],
		[LocationChangeDate] 	= 	PM.[HireDate]
FROM	Persons50 AS PM
		INNER JOIN ArchiveBAFFInEmployees 	AS AE 	ON	AE.[mapJobsID]			=	PM.[mapJobsID]
													AND	AE.[SSN]				=	PM.[SSN]
													AND	AE.[AddressChangeDate]	IS NULL
													AND	AE.[LocationChangeDate]	IS NULL
		INNER JOIN PersonsCampus 			AS PC	ON 	PC.[mapJobsID]			= 	PM.[mapJobsID]
													AND PC.[PersonsID]			= 	PM.[CampusPersonsID]
													AND PC.[SSN]				= 	PM.[SSN]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END

/******************************************************************
		Richard W Collins	5/16/2005
		Cascade errors to other tables if the records are not already 
		errored out.
*******************************************************************/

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

/*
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
*/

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
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate (no address changed)!'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate (address changed)!'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate (no address changed)!'
			WHEN 4 THEN 'Error There was a Problem Updating LocationChangeDate (address changed)!'
			WHEN 5 THEN 'Error There was a Problem Updating AddressChangeDate & LocationChangeDate!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

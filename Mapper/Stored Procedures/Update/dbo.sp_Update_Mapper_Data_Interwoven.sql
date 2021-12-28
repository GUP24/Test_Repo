CREATE PROCEDURE stage.sp_Update_Mapper_Data_Interwoven
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		Created		07/20/2005

History:	Richard W Collins		Modified	07/07/2006	BAEDI TD #1474 and ITG #39198
			Corrected issue with LocationChange not properly erroring out on report
			when no LocationChangeDate is provided.
			
			Gopala					Modified	07/13/2006  BAEDI TD #1501 and ITG #39198
			Added logic to update the LocationChangeDate if location change (per TD)

Notes:		

Sample:

exec 		sp_Update_Mapper_Data_Interwoven 77, 717
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intmapErrorCodesID 	int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 77
	SET @intJobsID 				= 717
*/

/******************************************************************
			
		If the AddressChangeDate is not on the file and there are no address changes
		then do not update the AddressChangeDate field.
		
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 			= 	CP.[AddressChangeDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND	P.[Zip]				=	CP.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]		=	P.[mapJobsID]
												AND	AE.[SSN]			=	P.[SSN]
												AND	AE.[AddressChangeDate]	IS NULL
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

	
/******************************************************************
			
		If the AddressChangeDate is not on the file and there are address changes
		then update the AddressChangeDate field to the FileLoadDate.
		
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 			= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[Zip]			!=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]		=	P.[mapJobsID]
												AND	AE.[SSN]			=	P.[SSN]
												AND	AE.[AddressChangeDate]	IS NULL
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

/******************************************************************
			
		If the LocationChangeDate is not on the file and there are no location changes
		then do not update the LocationChangeDate field.
		
*******************************************************************/

UPDATE	P
SET		[LocationChangeDate] 			= 	CP.[LocationChangeDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
												AND	CP.[EmployersID] 		= 	P.[EmployersID]
												AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID]=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
												AND	AE.[LocationChangeDate]	IS NULL
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[CampusPersonsID]				IS NOT NULL



IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/* TD #1501 Gopala (begin)
*/
/******************************************************************
		If the LocationChangeDate is not on the file and there is a location change
		then update the LocationChangeDate field with the FileLoadDate.
*******************************************************************/
UPDATE	P
SET		P.[LocationChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
												AND	CP.[EmployersID] 		= 	P.[EmployersID]
												AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID] !=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
												AND	AE.[LocationChangeDate]	IS NULL
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[CampusPersonsID]				IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END	

/******************************************************************
			
		If the LocationChangeDate is not on the file and there are is a location change
		then error out and display on the error report
		
		
*******************************************************************/
/*
UPDATE	P
SET		[ChangeFlag] = 'E'
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
												AND	CP.[EmployersID] 		= 	P.[EmployersID]
												AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID] !=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
												AND	AE.[LocationChangeDate]	IS NULL
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[CampusPersonsID]				IS NOT NULL



SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'Precept_LocationChangeDateNull_with_LocationChange'
*/
/* TD #1501 Gopala (end) */


--TD #1474
/*  OLD CODE
UPDATE	BP
SET		[ErrorFlag] = @intmapErrorCodesID
FROM	Persons50 AS P
		INNER JOIN BAFFInEmployees AS BP	ON	BP.[mapJobsID]		=	P.[mapJobsID]
											AND	BP.[PersonsID] 		= 	P.[PersonsID]
WHERE	P.[mapJobsID] 	= 	@intJobsID
AND		P.[ChangeFlag] 	= 	'E'
*/

-- New code TD #1474
UPDATE	BP
SET		[ErrorFlag] = @intmapErrorCodesID
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP		
			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
			AND	CP.[EmployersID] 		= 	P.[EmployersID]
			AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
			AND	CP.[EmployersLocationID] !=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	
			ON	AE.[mapJobsID]			=	P.[mapJobsID]
			AND	AE.[SSN]				=	P.[SSN]
			AND	AE.[LocationChangeDate]	IS NULL 
		INNER JOIN BAFFInEmployees AS BP	
			ON	BP.[mapJobsID]			=	P.[mapJobsID]
			AND	BP.[SSN] 				= 	P.[SSN]
			AND BP.[SSN]				= 	AE.[SSN]	
WHERE	P.[mapJobsID] 	= 	@intJobsID
AND		P.[ChangeFlag] 	= 	'E'



INSERT INTO mapErrors  
	
SELECT 	@intJobsID, 
		@intmapErrorCodesID, 
		E.RecordID, 
		'LocationChangeDate', 
		'BAFFInEmployees', 
		Null, 
		@cErrorTypeDflt, 
		@iInternalReviewDflt,
		@iExternalReviewDflt
FROM	BAFFInEmployees E
WHERE 	[mapJobsID] = @intJobsID
AND		[ErrorFlag] = @intmapErrorCodesID




IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END	


/******************************************************************
			
		If the AddressChangeDate and LocationChangeDate are not on the file and 
		this is a new hire then set both to HireDate
		
*******************************************************************/

UPDATE	P
SET		[LocationChangeDate] 	= 	P.[HireDate],
		[AddressChangeDate]		=	P.[HireDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
												AND	CP.[EmployersID] 		= 	P.[EmployersID]
												AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID] !=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
												AND	AE.[AddressChangeDate]	IS NULL
												AND	AE.[LocationChangeDate]	IS NULL
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NULL



IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END		
	
	

	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate with Campus AddressChangeDate'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate with FileLoadDate'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with Campus LocationChangeDate'
			WHEN 4 THEN 'Error There was a Problem Erroring out LocationChangeDate when a location change occured.'
			WHEN 5 THEN 'Error There was a Problem Updating LocationChangeDate And AddressChangeDate with HireDate'
			
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

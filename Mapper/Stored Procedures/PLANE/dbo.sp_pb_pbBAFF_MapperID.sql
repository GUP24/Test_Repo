CREATE PROCEDURE stage.sp_pb_pbBAFF_MapperID
						(
							@intEmployersID int, 
							@intJobsID 		int
						)

AS


/******************************************************************
Purpose :	This Proc will Create MapperIDs for Plane.biz records
			in the DataOutpbBAFFxxxxxx tables.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala						Created		10/30/2008

History:	

Notes:		

Sample:
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intBaseTranCount		int

DECLARE @vcPersonMapperPrefix	char(27)
DECLARE @vcDepMapperPrefix		char(24)


/*
DECLARE @intEmployersID 	int, 
		@intJobsID 			int

SELECT	@intEmployersID 	= XXX, 
		@intJobsID 			= XXX
*/

-- Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT
SET @vcPersonMapperPrefix 	= 'E0000000-0000-0000-0000-000'
SET @vcDepMapperPrefix 		= 'D0000000-0000-0000-0000-'

/**********************************************************************************************	
		Set up Mapper ID information
**********************************************************************************************/
-- 	BAFFInEmployees
UPDATE	EM
SET	    [MapperID] 			= 	@vcPersonMapperPrefix + REPLACE([SSN], '-', ''),
		[PersonsMapperID] 	= 	@vcPersonMapperPrefix + REPLACE([SSN], '-', '')
FROM	DataOutpbBAFFEmployees AS EM
WHERE	[mapJobsID] = @intJobsID


-- 	DataInBAFFEmployeeAdditionalInformation
/*
UPDATE	EA
SET		[PersonsID] 		= 	EM.[PersonsID],
		[PersonsMapperID] 	= 	EM.[PersonsMapperID],
		[MapperID] 			= 	EM.[PersonsMapperID]
FROM	DataOutpbBAFFEmployees AS EM
		INNER JOIN DataInBAFFEmployeeAdditionalInformation AS EA	ON	EA.[mapJobsID]	=	EM.[mapJobsID]
																	AND	EA.[SSN]		=	EM.[SSN]
WHERE	EM.[mapJobsID] = @intJobsID
*/

-- 	BAFFInEmployeeCoverage
UPDATE	EC
SET		[PersonsID] 		= 	EM.[PersonsID],
		[PersonsMapperID] 	= 	EM.[PersonsMapperID],
		[MapperID] 			= 	EM.[PersonsMapperID]
FROM	DataOutpbBAFFEmployees AS EM
		INNER JOIN DataOutpbBAFFEmployeeCoverage AS EC	ON	EC.[mapJobsID]	=	EM.[mapJobsID]
												AND	EC.[SSN]		=	EM.[SSN]
WHERE	EM.[mapJobsID] = @intJobsID


-- 	BAFFInDependents
UPDATE	DE
SET		[PersonsID] 		= 	EM.[PersonsID],
		[PersonsMapperID] 	= 	EM.[PersonsMapperID]
FROM	DataOutpbBAFFEmployees AS EM
		INNER JOIN DataOutpbBAFFDependents AS DE	ON	DE.[mapJobsID]		=	EM.[mapJobsID]
											AND	DE.[EmployeeSSN]	=	EM.[SSN]
WHERE	EM.[mapJobsID] = @intJobsID


UPDATE	DE
SET		[DependentsMapperID] 	= 	@vcDepMapperPrefix + 
									RIGHT( REPLICATE ( '0', 12 ) + CAST([DependentsID] AS varchar(12)), 12 ),
		[MapperID] 				= 	@vcDepMapperPrefix + 
									RIGHT( REPLICATE ( '0', 12 ) + CAST([DependentsID] AS varchar(12)), 12 )
FROM	DataOutpbBAFFDependents AS DE
WHERE	DE.[mapJobsID] = @intJobsID

-- 	BAFFInDependentCoverage
UPDATE	DC
SET		[PersonsID] 			= 	DE.[PersonsID],
		[PersonsMapperID] 		= 	DE.[PersonsMapperID],
		[DependentsMapperID] 	= 	DE.[DependentsMapperID],
		[MapperID] 				= 	DE.[MapperID]
FROM	DataOutpbBAFFDependents AS DE
		INNER JOIN DataOutpbBAFFDependentCoverage AS DC	ON	DC.[mapJobsID]		=	DE.[mapJobsID]
													AND	DC.[DependentsID]	=	DE.[DependentsID]
WHERE	DE.[mapJobsID] = @intJobsID


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFBeneficiaryCoveragePercents.'
			WHEN 2 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFCOBCoverage.'
			WHEN 3 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFCOBCoverageAssignment.'
			WHEN 4 	THEN 'Error! There was a Problem transferring data to DataInBAFFDependentAdditionalInformation.'
			WHEN 5 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFDependentCoverage.'
			WHEN 6 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFDependents.'
			WHEN 7 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFEmployeeAdditionalInformation.'
			WHEN 8 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFEmployeeCoverage.'
			WHEN 9 	THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFEmployeePendingCoverage.'
			WHEN 10 THEN 'Error! There was a Problem transferring data to DataOutSingleBAFFEmployees.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

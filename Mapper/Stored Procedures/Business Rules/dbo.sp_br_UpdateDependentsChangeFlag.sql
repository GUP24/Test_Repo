CREATE PROCEDURE stage.sp_br_UpdateDependentsChangeFlag
								(
								@intEmployersID	as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :   This stored procedure will mark the Change Flag in the
			Dependents66 table so it can be sync'd to campus.

Inputs  :   EmployersID
			JobID
			BAFFInDependents
			DependentsID
		
Returns :   None

Authors	:	Gopala								06/12/2008

History:	
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)


/******************************************************************
	Mark Records that will be UPDATED in Campus
******************************************************************/
UPDATE	D
SET		[ChangeFlag] 	= 	'U'
FROM	Dependents66 AS D
		INNER JOIN DependentsCampus PD
			ON 	D.[mapJobsID]	=	PD.[mapJobsID]
			AND D.[EmployerKey] 	= 	PD.[EmployerKey]
WHERE	D.[mapJobsID] 			=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	
UPDATE	D
SET		[ChangeFlag] 	= 	'U'
FROM	Dependents50 AS D
		INNER JOIN DependentsCampus PD
			ON 	D.[mapJobsID]	=	PD.[mapJobsID]
			AND D.[EmployerKey] 	= 	PD.[EmployerKey]
WHERE	D.[mapJobsID] 			=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	
	
/******************************************************************
	Mark Records that will be INSERTED in Campus
******************************************************************/
UPDATE	D
SET		[ChangeFlag] 	= 	'I'
FROM	Dependents66 AS D
		LEFT JOIN DependentsCampus PD
			ON 	D.[mapJobsID]	=	PD.[mapJobsID]
			AND D.[EmployerKey] 	= 	PD.[EmployerKey]
WHERE	D.[mapJobsID] 			=	@intJobsID
AND		PD.[MapperID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

UPDATE	D
SET		[ChangeFlag] 	= 	'I'
FROM	Dependents50 AS D
		LEFT JOIN DependentsCampus PD
			ON 	D.[mapJobsID]	=	PD.[mapJobsID]
			AND D.[EmployerKey] 	= 	PD.[EmployerKey]
WHERE	D.[mapJobsID] 			=	@intJobsID
AND		PD.[MapperID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating Change Flag to U'
			WHEN 2 THEN 'Error There was a Problem Updating Change Flag to I'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

create procedure stage.sp_conversion_NextYearPayCycleID
								(
								@intEmployersID as int, 
								@intJobsID 		as int,
								@vcTableName	as varchar(100),
								@vcFieldName	as varchar(100)
								)

AS


/******************************************************************
Purpose :	This Proc will convert PayCycleID to its appropriate value
			depending on whether it is an inbound or an outbound job.

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
			vcTableName		- Name of the table where conversion will take place
			vcFieldName		- Name of the field where the data resides
		
Returns :   None

Authors	:	Thuy Bui	09/15/2003

History:	

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

EXEC	sp_conversion_NextYearPayCycleID @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)


SELECT	@intDirection =
			CASE Direction
				WHEN 'IN' THEN 1
				ELSE 2
			END
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

IF @intDirection = 1
	SET @vcSQL = 
		'
		UPDATE	e
		SET		' + @vcFieldName + ' = cpc.PayCycleID
		FROM	' + @vcTableName + ' AS e
				INNER JOIN camEmployers AS ce ON ce.EmployerKey = ' + CAST(@intEmployersID AS VARCHAR) + '
				INNER JOIN camNextYearPayCycle AS cpc ON cpc.EmployersID = ce.EmployersID
					AND cpc.EmployerKey = CAST(e.' + @vcFieldName + ' AS varchar)
		WHERE	e.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND		e.mapJobsID = ' + CAST(@intJobsID AS varchar)
ELSE
	SET @vcSQL = 
		'
		UPDATE	e
		SET		' + @vcFieldName + ' = cpc.EmployerKey
		FROM	' + @vcTableName + ' AS e
				INNER JOIN camEmployers AS ce ON ce.EmployerKey = ' + CAST(@intEmployersID AS VARCHAR) + '
				INNER JOIN camNextYearPayCycle AS cpc ON cpc.EmployersID = ce.EmployersID
					AND cpc.PayCycleID = CAST(e.' + @vcFieldName + ' AS int)
		WHERE	e.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND		e.mapJobsID = ' + CAST(@intJobsID AS varchar)


--PRINT (@vcSQL)
EXEC (@vcSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem while converting PayCycleID'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

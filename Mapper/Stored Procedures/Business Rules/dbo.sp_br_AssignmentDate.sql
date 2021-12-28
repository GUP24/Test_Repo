CREATE PROCEDURE stage.sp_br_AssignmentDate
								(
								@intEmployersID as int, 
								@intJobsID 		as int,
								@vcTableName	as varchar(100),
								@vcFieldName	as varchar(100)
								)

AS


/******************************************************************
Purpose :	This Proc will initialize AddressChangeDate field to a specified date if it is null.

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
			vcTableName		- Name of the table where conversion will take place
			vcFieldName		- Name of the field where the data resides
			vcFieldVal		- Set FieldValue to this value
		
Returns :   None

Authors	:	Hung Bui	04/29/2003

History:	

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int
DECLARE	@vcTableName	varchar(100)
DECLARE	@vcFieldName	varchar(100)

SET @intEmployersID	= 49
SET @intJobsID		= 12
SET @vcTableName	= 'BAFFInEmployeeCoverage'
SET @vcFieldName	= 'AssignmentDate'

EXEC	sp_br_AssignmentDate @intEmployersID, @intJobsID, @vcTableName, @vcFieldName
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
		SET		' + @vcFieldName + ' = 
					CASE
						WHEN CAST(ISNULL([CoverageBeginDate], '''') AS datetime) > GETDATE() THEN CONVERT(varchar, GETDATE(), 101)
						ELSE [CoverageBeginDate]
					END
		FROM	' + @vcTableName + ' AS e
		WHERE	e.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND		e.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
		AND		' + @vcFieldName + ' IS NULL
		'
ELSE
	RETURN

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
			WHEN 1 THEN 'Error! There was a problem while initialize AssignmentDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

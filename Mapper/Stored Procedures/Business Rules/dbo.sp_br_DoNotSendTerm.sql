CREATE procedure stage.sp_br_DoNotSendTerm (
					@intJobsID			int,
					@vcTableName		varchar(255),
					@vcColumnName		varchar(255),
					@intTimeOrDays		int = 0,
					@varMapperID		varchar(50) = 'MapperID',
					@intPrintSQLOnly	int = 0
					)
						
AS

/******************************************************************
Purpose :   Do Not Send Term more than once or keeping term for a number of days

Inputs  :   intJobsID
			vcTableName
			vcColumnName
			intTimeOrDays
		
Returns :   None

Authors	:	Thuy Bui				??/??/????

History:	Thuy Bui				??/??/????	Created

Notes:		Thuy Bui				01/10/2005	Check for record w/ errorflag is null only

			Thuy Bui				05/17/2005	Per conversation w/ Sharon:
													1) Check for record in Archive table not ArchiveHistory table since
												History can be clear out for data > 90 days.
													2) w/o errorflag join
			Richard W Collins		7/22/2005	Added optional Parameter to Join DO and ADO tables besides 'MapperID'
												Added Debug Print Parameter

Sample:

exec 	[dbo].[sp_br_DoNotSendTerm] @intJobsID,
									'TableName',
									'ColumnName',
									x
*******************************************************************/

SET NOCOUNT ON


DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@vcSQL				varchar(2000)

DECLARE	@intUseEmployerKey	int

/*
DECLARE				@intJobsID		int,
					@vcTableName	varchar(255),
					@vcColumnName	varchar(255),
					@intTimeOrDays	int

SELECT				@intJobsID		= xx,
					@vcTableName	= 'DATAOutxxxx',
					@vcColumnName	= 'xxxxDate',
					@intTimeOrDays	= 0
*/

IF EXISTS(
			SELECT	sc.*
			FROM	sys.objects AS so
					INNER JOIN sys.columns AS sc ON 	sc.[object_id] 	= 	so.[object_id]
												AND	sc.[name]	=	'ProductBAFFCode'
			WHERE	so.[name] = @vcTableName
		)
	SET @intUseEmployerKey = 1
ELSE
	SET @intUseEmployerKey = 0


SET @intTimeOrDays = ISNULL(@intTimeOrDays, 0)

IF @intTimeOrDays = 1
	BEGIN
		IF @intUseEmployerKey = 1
			SET @vcSQL = 
				'
				UPDATE	DO
				SET		[ErrorFlag] = 98
				FROM	' + @vcTableName + ' AS DO
						INNER JOIN ' + 'Archive' + @vcTableName + ' AS ADO
							ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
							AND	ADO.[' + @varMapperID + '] 		= 	DO.[' + @varMapperID + ']
							AND	ISNULL(ADO.[ProductBAFFCode], '''') 		= 	ISNULL(DO.[ProductBAFFCode], '''')
							AND	ISNULL(ADO.[' + @vcColumnName + '], '''') 	= 	ISNULL(DO.[' + @vcColumnName + '], '''')
				WHERE	DO.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
				AND		DO.[ErrorFlag] IS NULL
				AND		DO.[' + @vcColumnName + '] IS NOT NULL
				'
		ELSE
			SET @vcSQL = 
				'
				UPDATE	DO
				SET		[ErrorFlag] = 98
				FROM	' + @vcTableName + ' AS DO
						INNER JOIN ' + 'Archive' + @vcTableName + ' AS ADO
							ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
							AND	ADO.[' + @varMapperID + '] 		= 	DO.[' + @varMapperID + ']
							AND	ISNULL(ADO.[' + @vcColumnName + '], '''') = ISNULL(DO.[' + @vcColumnName + '], '''')
				WHERE	DO.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
				AND		DO.[ErrorFlag] IS NULL
				AND		DO.[' + @vcColumnName + '] IS NOT NULL
				'
	END
ELSE
	IF @intTimeOrDays > 1
		BEGIN
			IF @intUseEmployerKey = 1
				SET @vcSQL = 
					'
					UPDATE	DO
					SET		[ErrorFlag] = 98
					FROM	' + @vcTableName + ' AS DO
							INNER JOIN ' + 'Archive' + @vcTableName + ' AS ADO
								ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
								AND	ADO.[' + @varMapperID + '] 		= 	DO.[' + @varMapperID + ']
								AND	ISNULL(ADO.[ProductBAFFCode], '''') 		= 	ISNULL(DO.[ProductBAFFCode], '''')
								AND	ISNULL(ADO.[' + @vcColumnName + '], '''') 	= 	ISNULL(DO.[' + @vcColumnName + '], '''')
					WHERE	DO.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
					AND		DO.[ErrorFlag] IS NULL
					AND		DO.[' + @vcColumnName + '] IS NOT NULL
					AND		DATEDIFF(d, CAST(DO.[' + @vcColumnName + '] AS datetime), GETDATE()) > ' + CAST(@intTimeOrDays AS varchar)
			ELSE
				SET @vcSQL = 
					'
					UPDATE	DO
					SET		[ErrorFlag] = 98
					FROM	' + @vcTableName + ' AS DO
							INNER JOIN ' + 'Archive' + @vcTableName + ' AS ADO
								ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
								AND	ADO.[' + @varMapperID + '] 		= 	DO.[' + @varMapperID + ']
								AND	ISNULL(ADO.[' + @vcColumnName + '], '''') 	= 	ISNULL(DO.[' + @vcColumnName + '], '''')
					WHERE	DO.[mapJobsID] 	= 	' + CAST(@intJobsID AS varchar) + '
					AND		DO.[ErrorFlag] 	IS 	NULL
					AND		DO.[' + @vcColumnName + '] IS NOT NULL
					AND		DATEDIFF(d, CAST(DO.[' + @vcColumnName + '] AS datetime), GETDATE()) > ' + CAST(@intTimeOrDays AS varchar)
		END
	ELSE
		RETURN


IF(@intPrintSQLOnly = 0)
		EXEC (@vcSQL)
	ELSE
		Print (@vcSQL)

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
			WHEN 1 THEN 'Error executing ' + @vcSQL
			
			ELSE 'Unknown error occured!!!!!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN




go
dba.stagetodbo
go

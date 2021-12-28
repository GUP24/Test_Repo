   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Insert_mapFieldRelations_Info]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Insert_mapFieldRelations_Info]
GO



CREATE PROCEDURE dbo.sp_Insert_mapFieldRelations_Info
								(	
								@vcVersion AS varchar(50)
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Weekly SBS COBRA New Hires Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			03/10/2003

History:	Hung Bui			03/10/2003		Created

Notes:		

Sample:

exec 	sp_Insert_mapFieldRelations_Info	'50'
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE	@vcSQL				varchar(8000)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @vcVersion		varchar(50)

	SET @vcVersion 			= '50'
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


DECLARE CsrTables CURSOR FOR

SELECT 	[name]
FROM   	sysobjects     
WHERE  	name like '%' + @vcVersion
AND		OBJECTPROPERTY(id, N'IsTable') = 1

DECLARE
    @vcTableName	varchar(50)

SET NOCOUNT ON

OPEN CsrTables

FETCH NEXT FROM CsrTables INTO @vcTableName

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	SET @vcSQL = 
    		'
    		INSERT	INTO mapFieldRelations
			SELECT 	-1,
					-1, ''' +
					@vcTableName + ''', ''' +
					LEFT(@vcTableName, LEN(@vcTableName) - LEN(@vcVersion)) + ''', 
					[Name],
					[Name],
					1,
					1

			FROM 	syscolumns 
			WHERE	id = object_id(N''[dbo].[' + @vcTableName + ']'')
			AND 	OBJECTPROPERTY(id, N''IsTable'') = 1
			'

		-- PRINT @vcSQL
		
		EXEC (@vcSQL)
    END

    FETCH NEXT FROM CsrTables INTO @vcTableName
    
END

CLOSE CsrTables
DEALLOCATE CsrTables

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


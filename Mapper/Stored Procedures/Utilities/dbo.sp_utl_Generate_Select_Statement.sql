SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_utl_Generate_Select_Statement]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_utl_Generate_Select_Statement]
GO



CREATE  PROCEDURE [dbo].[sp_utl_Generate_Select_Statement]
								(
								@intFileFormatsID as int,
								@intTablesID	  as int,
								@intErrorFlag	 as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will generate a select statement for proprietary jobs using
			the Product specific action flags

Inputs  :   @vcTableName
		
Returns :   None

Authors	:	Richard W Collins	03/14/2006

History:	Richard W Collins	03/14/2006		Created

Notes:		

Sample:

exec 		sp_utl_Generate_Select_Statement 637,626
*******************************************************************/


DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varTemp		varchar(5000)
DECLARE	@varTableName	varchar(255)

SET NOCOUNT ON

PRINT	'SELECT DISTINCT '
IF(@intErrorFlag = 0)
	BEGIN
		SELECT 	CASE WHEN CompareChanges > 1 THEN ' CASE WHEN ActionFlag' + cast(CompareChanges as varchar) + ' IS NOT NULL THEN ' + FieldName + ' ELSE NULL END AS [' + FieldName + '], ' 
					 WHEN CompareChanges <= 1 THEN FieldName + ', '
					END
		from 	mapFieldFormats 
		where 	mapFileFormatsID = @intFileFormatsID
		AND		mapTablesID = @intTablesID
		AND		FileActive = 1
		order by
				FieldOrder
	
	END
ELSE
	BEGIN
		SELECT 	CASE WHEN CompareChanges > 1 THEN ' CASE WHEN ActionFlag' + cast(CompareChanges as varchar) + ' IS NOT NULL AND ErrorFlag' + Cast(CompareChanges as varchar) + ' IS NULL THEN ' + FieldName + ' ELSE NULL END AS [' + FieldName + '], ' 
					 WHEN CompareChanges <= 1 THEN FieldName + ', '
					END
		from 	mapFieldFormats 
		where 	mapFileFormatsID = @intFileFormatsID
		AND		mapTablesID = @intTablesID
		AND		FileActive = 1
		order by
				FieldOrder
	END
		
SELECT 	@varTableName = TableName
FROM	mapTables
WHERE	mapTablesID = @intTablesID
		
PRINT	'FROM 	' + @varTableName 
PRINT	'WHERE 	mapJobsID = @intJobsID '
PRINT	'AND	ActionFlag IS NOT NULL '
PRINT	'AND	ErrorFlag IS NULL '


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


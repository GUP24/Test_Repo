CREATE PROCEDURE stage.[sp_sync_GetMaxPKID]
								(
								@varTableName 	as varchar(255)
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intTableID		int
DECLARE	@varPKFieldName	varchar(255)
DECLARE	@varMaxID		varchar(255)
DECLARE	@varSQL			varchar(max) = ''

--Get the Table ID from sysobjects for the specified TAble
SELECT	@intTableID = object_id
FROM	SYS.OBJECTS
WHERE	Name = @varTableName
AND		Type = N'U'


--Create Tmp Table to hold the key - Max Info stuff
CREATE TABLE #tmpKey
	(PKFieldName varchar(255), MaxID varchar(255))
	

--Get a list of Primary Keys
		select	@varSQL = @varSQL + '
						INSERT INTO #tmpKey
						SELECT	''' + subQuery.COLUMN_NAME + ''', CAST(MAX(' + subQuery.COLUMN_NAME + ') as varchar)
						FROM	' + @varTableName
		from (SELECT	COLUMN_NAME = convert(sysname,c.name),ic.index_column_id, c.name
			FROM	sys.indexes i
				inner join sys.index_columns ic
					on i.index_id = ic.index_id
						and i.object_id = ic.object_id
				inner join sys.columns c
					on i.object_id = c.object_id
						and ic.column_id = c.column_id
			where i.is_primary_key = 1
				and i.object_id = @intTableID
		) subQuery
		order by index_column_id, name
	
EXEC (@varSQL)

--Display the info
SELECT	PKFieldName + ' [' + ISNULL(MaxID,'') + ']' AS DisplayName,*
FROM	#tmpKey

DROP TABLE #tmpKey


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT	@varSPName = object_name(@@PROCID)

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

dba.stagetodbo
go

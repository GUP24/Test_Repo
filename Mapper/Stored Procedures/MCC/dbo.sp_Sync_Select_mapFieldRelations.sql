CREATE PROCEDURE stage.sp_Sync_Select_mapFieldRelations
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		05/06/2006

History:	

Notes:		

Sample:

exec 	sp_Sync_Select_mapFieldRelations	xxx, xxx
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT 	[mapEmployersID], 
		[mapJobsID], 
		[SourceTableName], 
		[DestTableName],
		[FieldName],
		[DestFieldName],
		[UpdateFlag],
		[TriggerUpdateFlag],
		[NumericValue]
FROM 	[mapFieldRelations]
WHERE	mapJobsID = @intJobsID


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
			WHEN 1 THEN 'Error There was a Problem getting data from mapFieldRelations.'
			ELSE 'Encountered unknown error!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

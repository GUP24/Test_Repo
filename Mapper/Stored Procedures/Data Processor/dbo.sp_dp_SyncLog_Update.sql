CREATE PROCEDURE stage.sp_dp_SyncLog_Update
								(
									@intSyncLogID		as int,
									@intInserts			as int,
									@intUpdates			as int,
									@intTotalRecords	as int
								)

AS


/******************************************************************
Purpose :	This Procedure will update a record in the mapSyncLog to 
			log total inserts / updates and set a date/time end stamp
			
Inputs  :   @intSyncLogID 		- SyncLogID
			@intInserts 		- # of Inserts 
			@intUpdates	 		- # of Updates
			@intTotalRecords 	- Total # of records cycled through
					
Returns :   @intSyncLogID		- Unique LogID for record created

Authors	:	Richard W Collins		03/24/2008

History:	
			
Notes:		

Sample:


DECLARE 	@intSyncLogID			int
DECLARE 	@intInserts				int
DECLARE 	@intUpdates				int
DECLARE 	@intTotalRecords		int


SET			@intSyncLogID		=	1
SET			@intInserts			=	50
SET			@intUpdates			=	75
SET			@intTotalRecords	= 	200

EXEC 		sp_dp_SyncLog_Update	@intSyncLogID,
									@intInserts,
									@intUpdates,
									@intTotalRecords


*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE @varSPName				varchar(500)


/*
DECLARE 	@intSyncLogID			int
DECLARE 	@intInserts				int
DECLARE 	@intUpdates				int
DECLARE 	@intTotalRecords		int

SET			@intSyncLogID			=	1
SET			@intInserts				=	50
SET			@intUpdates				=	75
SET			@intTotalRecords		= 	200
	
*/

SET NOCOUNT ON


IF(EXISTS(SELECT * FROM mapSyncLog WHERE mapSyncLogID = @intSyncLogID))
BEGIN

	UPDATE	ms
	SET		Inserts 		= @intInserts,
			Updates 		= @intUpdates,
			TotalRecords 	= @intTotalRecords,
			EndDate = getdate()
	FROM	mapSyncLog ms
	WHERE	mapSyncLogID = @intSyncLogID
			
		
END




SET NOCOUNT OFF


RETURN


ERRORHANDLER:

	ROLLBACK TRANSACTION
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem querying the mapDataMover table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_insert_JobLog]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_insert_JobLog]
GO



CREATE PROCEDURE [dbo].[sp_insert_JobLog]	(
										@intJobsID 				int,
										@intRunID				int,
										@intProcessOrder		smallint,
										@intFunctionID			int,
										@intStatus				tinyint,
										@decTickCount			decimal(18),
										@varProcessDescription	varchar(100) 	= NULL,
										@intErrorCode			int			 	= NULL,
										@varErrorDescription	varchar(255)	= NULL
										)


AS


/******************************************************************
Purpose :   	This Proc will 

Inputs  :   	
				@intJobsID 				int,
				@intProcessOrder		smallint,
				@varProcessName			varchar(50),
				@varProcessDescription	varchar(50),
				@intErrorCode			int,
				@varErrorDescription	varchar(50),
				@intStatus				tinyint
				@decTickCount
		
Returns :   	None

Authors	:	Christopher Richards		4/19/2002

History:	Thuy Bui					06/16/2004		Modified
														Added more columns

Notes:		This will log the record into the JobLog Table
				
*******************************************************************/

DECLARE	@intTestMode			int
DECLARE	@intFileLoadLogID		int
DECLARE	@intTrackFLL			int

-- TNB 20040616 CODECHANGE
DECLARE	@intNextYearMode		int
DECLARE	@intOutboundChangesOnly	int
DECLARE	@intAuditMode			int
DECLARE	@intSourceServerAddressID	int
DECLARE	@intDestServerAddressID		int

--Get the TestMode ID
SELECT	@intTestMode = ISNULL([TestMode], 1),
		@intNextYearMode = ISNULL([NextYearMode], 0),
		@intOutboundChangesOnly = ISNULL([OutboundChangesOnly], 0),
		@intAuditMode = ISNULL([AuditMode], 0)
FROM	mapJobsPrefs
WHERE	mapJobsID = @intJobsID


--Get the TestMode ID
SELECT	@intSourceServerAddressID 	= 	[SourceServerAddressID],
		@intDestServerAddressID 	= 	[DestServerAddressID]
FROM	mapJobs
WHERE	mapJobsID = @intJobsID


/*
IF 	@intTestMode IS NULL
	BEGIN
		SET	@intTestMode = 1
	END		
*/


--See if we should be tracking the FileLoadLogID
SELECT	@intTrackFLL = MAX(UsesMapFileLoadLogID)
FROM	mapProcessOrder
WHERE	mapJobsID = @intJobsID
AND		ProcessOrder <= @intProcessOrder


IF	@intTrackFLL = 1 
	BEGIN
		--Get the mapFileLoadLogID
		SELECT	@intFileLoadLogID = MAX(mapFileLoadLogID)
		FROM	mapFileLoadLog
		WHERE	mapJobsID = @intJobsID
	END
ELSE
	SET	@intFileLoadLogID = NULL


INSERT 	INTO [mapJobsLog] 
		(
		[mapJobsID],
		[RunID],
		[TestMode],
		[NextYearMode],
		[OutboundChangesOnly],
		[AuditMode],
		[SourceServerAddressID],
		[DestServerAddressID],
		[mapFileLoadLogID],
		[ProcessOrder],
		[mapFunctionsID],
		[ProcessDescription],
		[ErrorCode],
		[ErrorDescription],
		[Status],
		[TickCount],
		[DataChangeDate]
		)
SELECT 
		@intJobsID, 		
		@intRunID,
		@intTestMode,
		@intNextYearMode,
		@intOutboundChangesOnly,
		@intAuditMode,
		@intSourceServerAddressID,
		@intDestServerAddressID,
		@intFileLoadLogID,
		@intProcessOrder,		
		@intFunctionID,			
		@varProcessDescription,	
		@intErrorCode,			
		@varErrorDescription,	
		@intStatus,				
		@decTickCount,
		GetDate()
				

GO		

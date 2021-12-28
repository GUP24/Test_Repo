/****** Object:  Stored Procedure dbo.sp_update_mapJobsQueue    Script Date: 2002-06-25 1:02:51 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_mapJobsQueue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_mapJobsQueue]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_mapJobsQueue    Script Date: 2002-06-25 1:02:51 PM ******/

CREATE procedure [dbo].[sp_update_mapJobsQueue](@intmapJobsQueueID	int,
												@intJobStatus		int,
												@intClearEmailRequests int = 0)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			03/13/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				Update job status in the mapJobsQueue table.
**
** MODIFICATION HISTORY:	Hung Bui				04/21/2002		Changed Status from bit to int
**
**							Richard W Collins		02/03/2006		TD #1036 
																	Added code to not send email request if the SMTP
																	failed to send the email.  This will prevent the next 
																	successful job execution from sending 2 emails.		
**
*/

DECLARE @intJobsID as int
DECLARE @intFileLoadLogID as int
DECLARE @intJobsEmailRequestsID as int
DECLARE @dteProcessDate as datetime

SET @intFileLoadLogID = 0

UPDATE	mjq
SET		[Status] = @intJobStatus
FROM	mapJobsQueue AS mjq
WHERE	mapJobsQueueID = @intmapJobsQueueID


-- TD #1036
IF(@intJobStatus != 5)
	BEGIN

		SELECT @intJobsID = mapJobsID
		FROM	mapJobsQueue 
		WHERE	mapJobsQueueID = @intmapJobsQueueID


		SELECT	TOP 1	@intFileLoadLogID 	=	mapFileLoadLogID, 
					 	@dteProcessDate 	=	LoadDateTime
		FROM	mapFileLoadLog mfll
		WHERE	mfll.[mapJobsID] = @intJobsID
		and		mfll.[LoadDateTime] >= Convert(varchar,getdate(),10)
		ORDER BY
				mapFileLoadLogID DESC
		
		
		IF (ISNULL(@intFileLoadLogID,0) = 0)
			BEGIN
				SET @dteProcessDate = Getdate()
			END
			
		SELECT TOP 1 @intJobsEmailRequestsID = mapJobsEmailRequestsID
		FROM	mapJobsEmailRequests mjer
		WHERE	mjer.[mapJobsID] = @intJobsID
		ORDER BY 
				mapJobsEmailRequestsID DESC
	
		UPDATE	mjer
		SET		mapFileLoadLogID = @intFileLoadLogID,
				ProcessDateTime =  @dteProcessDate
		FROM	mapJobsEmailRequests mjer
		WHERE	mjer.[mapJobsEmailRequestsID] = @intJobsEmailRequestsID
	END


IF ( (ISNULL(@intClearEmailRequests,0) != 0) AND (ISNULL(@intJobStatus,0) = 99) )
	BEGIN
	
		UPDATE	mjer
		SET		SentFlag = 99
		FROM	mapJobsEmailRequests mjer
		INNER JOIN	mapJobsQueue mjq ON mjq.[mapJobsID] = mjer.[mapJobsID]
		WHERE	mjq.[mapJobsQueueID] = @intmapJobsQueueID
		AND		mjer.[SentFlag] = 0
		
	END	
	
	
END






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


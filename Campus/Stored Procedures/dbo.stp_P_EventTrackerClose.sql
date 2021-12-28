if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_P_EventTrackerClose]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_EventTrackerClose]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_P_EventTrackerClose
	@intEventTrackerID int
AS

/********************************************************************************
FOR:		Event Tracker Back End Process
CAMPUS VERSION: 6.6
DATE CREATED:	05/16/2005
AUTHOR: 	Carlis Knight
DESCRIPTION	Will close all open event if Event close date is less than today's date.
		This is the back end process.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
_______________________________________________________________________________
********************************************************************************/

SET NOCOUNT ON

UPDATE 	EventTracker 
SET	StatusFlag = 0, DateClosed = getdate() 
WHERE	EventTrackerID = @intEventTrackerID

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

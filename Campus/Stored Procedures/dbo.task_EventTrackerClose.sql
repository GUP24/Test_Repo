if exists (select * from sysobjects where id = object_id(N'[dbo].[task_EventTrackerClose]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_EventTrackerClose]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_EventTrackerClose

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
6/8/2005	Subhash		Event is closed on the EventCloseDate value
********************************************************************************/

SET NOCOUNT ON

SELECT 	EventTrackerID
FROM	EventTracker 
WHERE	StatusFlag IN (1,2)
	AND DateDiff(Day,EventCloseDate,getdate()) >= 0
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

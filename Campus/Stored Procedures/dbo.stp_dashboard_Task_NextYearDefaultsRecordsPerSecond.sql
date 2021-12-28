CREATE PROCEDURE stage.stp_dashboard_Task_NextYearDefaultsRecordsPerSecond
	@StartDateTime as datetime, @EndDateTime as datetime
AS

/********************************************************************************
FOR: Returning simple information to the dashboard monitoring system.
	 This returns the Records Processed Count for PPP
CAMPUS VERSION: [8.9]
DATE CREATED:	[9/23/2008]
AUTHOR: 	[Leland Von Hollen]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________

********************************************************************************/

SET NOCOUNT ON

exec stp_dashboard_TaskData @StartDateTime, @EndDateTime, 2, 'RecordsPerSecond'
CREATE PROCEDURE stage.stp_dashboard_TotalLogons
	@StartDateTime as datetime, @EndDateTime as datetime
AS

/********************************************************************************
FOR: Returning simple information to the dashboard monitoring system.
	 This returns the total logons in a given window
CAMPUS VERSION: [8.9]
DATE CREATED:	[9/23/2008]
AUTHOR: 	[Leland Von Hollen]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________

********************************************************************************/

SET NOCOUNT ON


select count(*) 
from campuslogon
where LogonDateTime Between @StartDateTime and @EndDateTime


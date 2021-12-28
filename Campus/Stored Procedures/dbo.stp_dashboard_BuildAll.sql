CREATE PROCEDURE [stage].[stp_dashboard_BuildAll]      
AS      
      
/********************************************************************************      
FOR: Master Procedure for building the DashboardData table and calling the individual build procedures  
CAMPUS VERSION: [9.5]      
DATE CREATED: [4/23/2009]      
AUTHOR:  [Leland Von Hollen]      
      
MODIFICATION HISTORY:      
DATE       MODIFIED BY         DESCRIPTION      
04/28/2009	Leland				Added back in the logic to purge data over 1 day old
________________________________________________________________________________      
      
********************************************************************************/      
  
SET NOCOUNT ON  


delete from DashboardData where InsertDate < (GetDate() - 1)  
  
--eeDashboardTypeID 0  
if not exists (select * from DashboardData where DashboardID = 0 and InsertDate > (GetDate()-(1.5/1440)))  
 exec stp_dashboard_BuildWebServerPageData  
  
--eeDashboardTypeID 1  
if not exists (select * from DashboardData where DashboardID = 1 and InsertDate > (GetDate()-(15.0/1440)))  
exec stp_dashboard_BuildOvernightJobData  
  
dba.stagetodbo

select * from dashboarddata

exec stp_dashboard_BuildAll

select * from dashboarddata
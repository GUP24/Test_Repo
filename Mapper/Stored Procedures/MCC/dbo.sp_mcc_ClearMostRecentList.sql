   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_ClearMostRecentList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_ClearMostRecentList]
GO



CREATE PROCEDURE [dbo].[sp_mcc_ClearMostRecentList]
	(
			@intmccLoginID as int

     )  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc will remove all jobs from the mapJobRecent Table 
			up to a maximum of 5 jobs per LoginID
	
  
  
Inputs  :   mccLoginID
    
Returns :   (none)
 
  
Authors :  Richard W Collins	12/12/2007
  
History:   
  
Notes:    
  
Sample:  
  
exec  sp_mcc_ClearMostRecentList 40
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @intJobCount  int      
DECLARE @intMaxCount  int      
    
/*  
DECLARE @intJobsID  as int 
DECLARE @intmccLoginID as int
  
SET  @intJobsID = 1000
SET @intmccLoginID = 40

*/  
  
SET NOCOUNT ON


DELETE
FROM 	mapJobsRecent 
WHERE	mccLoginID = @intmccLoginID


		

SET NOCOUNT OFF





GO


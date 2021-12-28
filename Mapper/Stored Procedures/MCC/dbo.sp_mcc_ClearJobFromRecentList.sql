   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_mcc_ClearJobFromRecentList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_mcc_ClearJobFromRecentList]
GO



CREATE PROCEDURE [dbo].[sp_mcc_ClearJobFromRecentList]
	(
			@intJobsID as int,
			@intmccLoginID as int

     )  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc will remove a specified job from the mapJobRecent Table 
			
	
  
  
Inputs  :   JobsID,
			mccLoginID
    
Returns :   (none)
 
  
Authors :  Richard W Collins	12/10/2007
  
History:   
  
Notes:    
  
Sample:  
  
exec  sp_mcc_ClearJobFromRecentList 1000, 40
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
FROM	mapJobsRecent
WHERE 	mccLoginID 	= @intmccLoginID
AND		mapJobsID = @intJobsID

		

SET NOCOUNT OFF





GO


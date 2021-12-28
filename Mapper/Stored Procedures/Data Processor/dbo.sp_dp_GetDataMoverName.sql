SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAOUT_ICW_C06_COBRA    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dp_GetDataMoverName]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dp_GetDataMoverName]
GO

  
CREATE PROCEDURE [dbo].[sp_dp_GetDataMoverName]  
        (  
        	@intJobsID				as int,
        	@varDataMoverName		as varchar(50) OUTPUT,
        	@varDestEnvironment 	as varchar(50) OUTPUT

        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : 	This procedure will return the DataMover Command Name to 
			execute one or more DataMover Commands from the Process Order
  
Inputs  :  	@intJobType - Jobs ID Type
    
Returns :   @varDataMoverName 		- DataMover Command name
		   	@varDestEnvironment 	- DataMover Dest Environment name
  
Authors : 	Richard W Collins  06/12/2008
  
History:   
  
Notes:    
  
Sample:  

DECLARE 	@intJobsID				int
DECLARE 	@varDataMoverName		varchar(50)
DECLARE 	@varDestEnvironment	varchar(50)

SET			@intJobsID		= 973

  
exec sp_dp_GetDataMoverName @intJobsID, @varDataMoverName OUTPUT, @varDestEnvironment OUTPUT

print @varDataMoverName
print @varDestEnvironment

*******************************************************************/  
  
DECLARE @intError     int  
DECLARE @varMessage     varchar(255)  
DECLARE @varSPName     varchar(50)  
 
/*  
   

	DECLARE 	@intJobsID				int
	DECLARE 	@varDataMoverName		varchar(50)
	DECLARE		@varDestEnvironment		varchar(50)
	
	SET			@intJobsID				= 973

  
*/  
  
SET NOCOUNT ON  

  
SELECT 	@varDataMoverName = ISNULL(mpo.TableName,''),
		@varDestEnvironment = ISNULL(mpo.TableFieldName,'')
FROM	mapFunctions mf
		INNER JOIN mapProcessOrder mpo
			ON mf.mapFunctionsID = mpo.mapFunctionsID
WHERE 	mpo.mapJobsID = @intJobsID
AND		mf.FunctionName = 'BADataMover'





SET NOCOUNT OFF
  
   
RETURN  


  

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

 
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_VWB_Life70_Coverage_Without_Active_Employee]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_VWB_Life70_Coverage_Without_Active_Employee]
GO
 
CREATE procedure [dbo].[sp_ec_VWB_Life70_Coverage_Without_Active_Employee]  
(   
	@intJobsId       int,  
	@varTableName      varchar(255),
	@varActiveStatus	varchar(255),
	@varErrorType      char(1) = Null,  
	@intInternalReview     int = Null,  
	@intExternalReview     int = Null,  
	@intPrintSQLOnly    int = 0  
)  
   
/******************************************************************  
Purpose :   This will check to see if a Life70 Coverage record has no
			associated Employee Record which is Active in Campus.  
    
Inputs  :   EmployersID  
   			JobID  
   			The DataInVWBLife70 Table  
    
Returns :   None  
  
Author : 	Richard W Collins 	09/27/2006  TD #1365 (BAEDI) and ITG #41987  
  
History :  	Richard W Collins 	03/25/2008  TD #2900 (BAEDI) and ITG #75942  
  			Updated logic to error out only those deductions with non-zero amounts
  			
Notes :    
  
Sample :  
  
DECLARE @intEmployersID	int  
DECLARE @intJobsID    	int  
DECLARE @vcTableName  	varchar(100)  
  
SET @intEmployersID  	= 92  
SET @intJobsID    		= 905  
SET @vcTableName   		= 'DataInVWBLife70'  
  
  
EXEC  sp_ec_VWB_Life70_Coverage_Without_Active_Employee @intEmployersID, @intJobsID, @vcTableName  
  
*******************************************************************/  
  
AS  

DECLARE @intmapErrorCodesID  int  
DECLARE @iErrNo     int  
DECLARE @iInternalReviewDflt int  
DECLARE @iExternalReviewDflt int  
  
DECLARE @cErrorTypeDflt   char(1)  
DECLARE @varSelect     varchar(8000)  
DECLARE @vcMsg      varchar(1000)  
  
SET NOCOUNT ON  
  
/*  
DECLARE @intEmployersID  int  
DECLARE @intJobsID    int  
DECLARE @varTableName   varchar(100)  
DECLARE @varErrorType   as char(1)  
DECLARE @intInternalReview  as int  
DECLARE @intExternalReview  as int  
DECLARE @intPrintSQLOnly as int  
  
SET @intEmployersID  	= 92  
SET @intJobsID    		= 905  
SET @varTableName   	= 'DataInVWBLife70'  
SET @varErrorType   	= Null  
SET @intInternalReview  = Null  
SET @intExternalReview  = Null  
SET @intPrintSQLOnly 	= 1  
*/  


DECLARE @intNextYearMode 		int
DECLARE @varCoverageTableName	varchar(50)

SELECT 	@intNextYearMode = NextYearMode
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsId

IF(@intNextYearMode = 1)
	SET @varCoverageTableName = 'NextYearPersonCoverageCampus'
ELSE
	SET @varCoverageTableName = 'PersonCoverageCampus'

  
--Error Logging   
SELECT @intmapErrorCodesID = mapErrorCodesID,  
  @cErrorTypeDflt = ErrorTypeDefault,  
  @iInternalReviewDflt = InternalReviewDefault,  
  @iExternalReviewDflt = ExternalReviewDefault  
  
FROM  mapErrorCodes  
  
WHERE  LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_VWB_Life70_Coverage_Without_Active_Employee'  
  
SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))  
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))  
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))  
  
SET @varSelect =    
 '  
 UPDATE tn  
 SET  ErrorFlag = ' + Cast(@intmapErrorCodesID as varchar) + '  
 FROM  ' + @varTableName + ' AS tn  
   	INNER JOIN PersonsCampus PC  
    	ON PC.[mapJobsID] = tn.[mapJobsID]  
		AND PC.[SSN] = tn.[SocialSecurityNumber]  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '  
 AND  	PC.[eePersonStatusID] NOT IN (' + @varActiveStatus + ')
 AND	tn.[DeductionAmt] > 0.0
 '  
   
  
IF(@intPrintSQLOnly = 1)  
 PRINT @varSelect  
ELSE  
 EXEC(@varSelect)  
   
  
IF @@ERROR != 0  
 BEGIN  
  SET @iErrNo = 1  
  
  GOTO ERRORHANDLER  
 END  
  

-- Modified to show only one record per Employee regardless of the # of actual coverages sent
  
SET @varSelect =    
 '  
 INSERT INTO mapErrors  
 SELECT  ' + CONVERT(varchar(20), @intJobsID) + ', ' + CONVERT(varchar(20), @intmapErrorCodesID) + ', Max(tn.RecordID), ''SocialSecurityNumber'', ''' + @varTableName + ''', Null, ''' +  
   @varErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '  
  FROM  ' + @varTableName + ' AS tn  
   	INNER JOIN PersonsCampus PC  
    	ON PC.[mapJobsID] = tn.[mapJobsID]  
		AND PC.[SSN] = tn.[SocialSecurityNumber]  
 WHERE  tn.[mapJobsID] = ' + CONVERT(varchar(10), @intJobsId) + '  
 AND  	PC.[eePersonStatusID] NOT IN (' + @varActiveStatus + ') 
 AND	tn.[DeductionAmt] > 0.0
 Group By tn.[SocialSecurityNumber]
 '  
    
IF(@intPrintSQLOnly = 1)  
 	PRINT @varSelect  
ELSE  
 	EXEC(@varSelect)  
  
IF @@ERROR != 0  
 	BEGIN  
  		SET @iErrNo = 2  
  
  		GOTO ERRORHANDLER  
 	END  
  
RETURN  
  
ERRORHANDLER:  
 SELECT @vcMsg =   
  	CASE @iErrNo  
   		WHEN 1 THEN 'sp_ec_VWB_Life70_Coverage_Without_Active_Employee :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect  
  
   		WHEN 2 THEN 'sp_ec_VWB_Life70_Coverage_Without_Active_Employee :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect  
  END  
  
 RAISERROR(@vcMsg, 16, 1)  
  
 RETURN  
  




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

  
  
  
  
  
  
  
  
  

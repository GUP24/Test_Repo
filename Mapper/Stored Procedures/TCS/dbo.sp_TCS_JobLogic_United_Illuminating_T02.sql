CREATE PROCEDURE stage.sp_TCS_JobLogic_United_Illuminating_T02
       (  
        @intClientID	  	as int,   
		@intJobID    		as int,
		@intSystemID		as int,
		@intJobRunLogID		as int,
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
       )  
  
  
AS  
  
  
/******************************************************************  
Purpose :	Perform custom job logic for the UIL T02
  
Inputs  :   

Returns :   None  
  
Authors :	Jeremy Gannaway		07/25/2011  
  
History:    
 
Notes:  
 
*******************************************************************/  

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int
	DECLARE @intSystemID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 20010
	SET		@intJobID 			= 1618
	SET		@intSystemID		= 1
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
	
	EXEC sp_TCS_JobLogic_United_Illuminating_T02	@intClientID,
									@intJobID,
									@intSystemID,
									@intJobRunLogID,
									@intTestMode,
									@intAuditMode,
									@intTrackChanges
*/

  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)

SET @varSPName = 'sp_TCS_JobLogic_United_Illuminating_T02'

/*************************************************************************
  UIL STD Peg Mapping 
*************************************************************************/ 

SET	@varLogMsg = 'UIL STD Peg Mapping'

UPDATE Cov
SET PolicyEligibilityGroupClass = 
	CASE 
		WHEN Field32 = '115406' THEN 
			CASE 
				WHEN Field33 = '301' AND Field28 = 'H' THEN '001' 
				WHEN Field33 = '301' AND Field28 = 'S' THEN '002' 
				WHEN Field33 = '302' AND Field28 = 'H' THEN '003' 
				WHEN Field33 = '302' AND Field28 = 'S' THEN '004' 
			END 
		WHEN Field32 = '115407' THEN 
			CASE 
				WHEN Field28 = 'H' THEN '001' 
				WHEN Field28 = 'S' THEN '002' 
			END 
		WHEN Field32 = '115345' THEN 
			CASE 
				WHEN Field28 = 'H' THEN '001' 
				WHEN Field28 = 'S' THEN '002' 
			END 
	END
FROM DataIOGeneric_5 D
	INNER JOIN DataIOTCSCoverage Cov
		ON D.mapJobID = Cov.mapJobId
		AND D.Field1 = Cov.EmployeeID
		AND Cov.Product = '0469'
WHERE D.mapJobID = @intJobID
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END

/*************************************************************************
  Effective Date of Employee Coverage Mapping - Policy 00115406
*************************************************************************/ 

SET	@varLogMsg = 'Effective Date of Employee Coverage Mapping - Policy 00115406'

UPDATE Cov
SET EffectiveDateofEmployeeCoverage = 
	CONVERT(VARCHAR, DATEADD(mm, 6, CONVERT(DATETIME, EffectiveDateofEmployeeCoverage)), 101)
FROM DataIOTCSCoverage Cov
WHERE Cov.mapJobID = @intJobID
	AND Cov.Policy = '00115406'
	AND Cov.PolicyEligibilityGroupClass IN ('001','002')
	AND ISDATE(EffectiveDateofEmployeeCoverage) = 1

UPDATE Cov
SET EffectiveDateofEmployeeCoverage = 
	CONVERT(VARCHAR, DATEADD(dd, 30, CONVERT(DATETIME, EffectiveDateofEmployeeCoverage)), 101)
FROM DataIOTCSCoverage Cov
WHERE Cov.mapJobID = @intJobID
	AND Cov.Policy = '00115406'
	AND Cov.PolicyEligibilityGroupClass IN ('003','004')
	AND ISDATE(EffectiveDateofEmployeeCoverage) = 1
		
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END

/*************************************************************************
  Effective Date of Employee Coverage Mapping - Policy 00115407
*************************************************************************/ 

SET	@varLogMsg = 'Effective Date of Employee Coverage Mapping - Policy 00115407'

UPDATE Cov
SET EffectiveDateofEmployeeCoverage = 
	CONVERT(VARCHAR, DATEADD(yy, 1, CONVERT(DATETIME, EffectiveDateofEmployeeCoverage)), 101)
FROM DataIOTCSCoverage Cov
WHERE Cov.mapJobID = @intJobID
	AND Cov.Policy = '00115407'
	AND ISDATE(EffectiveDateofEmployeeCoverage) = 1
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END
 
/*************************************************************************
  Effective Date of Employee Coverage Mapping - Policy 00115345
*************************************************************************/ 

SET	@varLogMsg = 'Effective Date of Employee Coverage Mapping - Policy 00115345'

UPDATE Cov
SET EffectiveDateofEmployeeCoverage = 
	CONVERT(VARCHAR, DATEADD(dd, 30, CONVERT(DATETIME, EffectiveDateofEmployeeCoverage)), 101)
FROM DataIOTCSCoverage Cov
WHERE Cov.mapJobID = @intJobID
	AND Cov.Policy = '00115345'
	AND ISDATE(EffectiveDateofEmployeeCoverage) = 1
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END

/*************************************************************************
  Update Trailer Record Counts
*************************************************************************/ 

SET	@varLogMsg = 'Update Trailer Record Counts'

EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID 
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END
 
RETURN  
  
ERRORHANDLER:  
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

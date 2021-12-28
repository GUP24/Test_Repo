CREATE PROCEDURE stage.sp_TrackChanges_VRS_L01  
        (    
          @intClientID		 as int,     
          @intJobID			 as int, 
          @intJobRunLogID	 as int,    
          @intTestMode		 as int,    
          @intAuditMode		 as int,
          @intTrackChanges	 as int         
        )    
  
  
AS  

/******************************************************************  
Purpose :	This Proc will perform post-track change logic to the 
			VRS L01
  
Inputs  :   ClientID  
			JobID  
			LoadLogID  
			TestMode  
			AuditMode  
			TrackChanges 
  
Returns :   None  
  
Authors :	Jeremy Gannaway   09/15/2011
  
History:   
  
Notes:   

Example:	EXEC dbo.[sp_TrackChanges_VRS_L01]	@intClientID=20023, 
														@intJobID=1468, 
														@intJobRunLogID =-1,
														@intTestMode=0,
														@intAuditMode=0,
														@intTrackChanges=1
														
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)
DECLARE @intSystemID		int

SET @intSystemID = 3

SET  @varSPName = 'sp_TrackChanges_VRS_L01'  
/*************************************************************************
 Update Header and Footer Record Counts
*************************************************************************/ 
SET  @varLogMsg = 'Update Header and Footer Record Counts'

DECLARE @Records int            
                       
SELECT @Records = COUNT(*) + 2          
FROM DataIOGenericBAS            
WHERE mapJobID = @intJobID            
	AND mapRecordType = 'DTL'
	AND mapErrorCode IS NULL
	AND mapDirectionFlag = 0  
	AND mapActionCode IS NOT NULL

UPDATE D
SET Field5 = CONVERT(varchar, @Records)
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'HDR'

UPDATE D
SET Field2 = CONVERT(varchar, @Records)
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'FTR'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Create DCP Records Displaying Only Fields that Have Changed
*************************************************************************/ 
SET  @varLogMsg = 'Create DCP Records Displaying Only Fields that Have Changed'

--Changed Records
INSERT INTO DataIOGeneric_5 
	([mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,[mapRecordType]            
	,[mapActionCode]            
	,[mapErrorCode]            
	          
	,[KeyField1]            
	,[KeyField2]            
	,[KeyField3]            
	,[Field1]
	,[Field2]
	,[Field3]
	,[Field4]
	,[Field5]
	,[Field6]
	,[Field7]
	,[Field8]
	,[Field9]
	,[Field10]
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field23])
SELECT DISTINCT @intJobID							-- [mapJobID]            
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'DCP'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,D.KeyField1
	,D.KeyField2
	,D.KeyField3
	,D.Field1
	,D.Field2
	,D.Field3
	,CASE WHEN ISNULL(D.Field4,'') = ISNULL(A.Field4,'') THEN '' ELSE D.Field4 END
	,CASE WHEN ISNULL(D.Field5,'') = ISNULL(A.Field5,'') THEN '' ELSE D.Field5 END
	,CASE WHEN ISNULL(D.Field6,'') = ISNULL(A.Field6,'') THEN '' ELSE D.Field6 END
	,CASE WHEN ISNULL(D.Field7,'') = ISNULL(A.Field7,'') THEN '' ELSE D.Field7 END
	,CASE WHEN ISNULL(D.Field8,'') = ISNULL(A.Field8,'') THEN '' ELSE D.Field8 END
	,CASE WHEN ISNULL(D.Field9,'') = ISNULL(A.Field9,'') THEN '' ELSE D.Field9 END
	,CASE WHEN ISNULL(D.Field10,'') = ISNULL(A.Field10,'') THEN '' ELSE D.Field10 END
	,CASE WHEN ISNULL(D.Field11,'') = ISNULL(A.Field11,'') THEN '' ELSE D.Field11 END
	,CASE WHEN ISNULL(D.Field12,'') = ISNULL(A.Field12,'') THEN '' ELSE D.Field12 END
	,CASE WHEN ISNULL(D.Field13,'') = ISNULL(A.Field13,'') THEN '' ELSE D.Field13 END
	,CASE WHEN ISNULL(D.Field14,'') = ISNULL(A.Field14,'') THEN '' ELSE D.Field14 END
	,CASE WHEN ISNULL(D.Field15,'') = ISNULL(A.Field15,'') THEN '' ELSE D.Field15 END
	,CASE WHEN ISNULL(D.Field16,'') = ISNULL(A.Field16,'') THEN '' ELSE D.Field16 END
	,CASE WHEN ISNULL(D.Field23,'') = ISNULL(A.Field23,'') THEN '' ELSE D.Field23 END
FROM DataIOGenericBAS D
INNER JOIN ArchiveDataIOGenericBAS A
		ON D.mapJobID = A.mapJobID
		AND D.KeyField1 = A.KeyField1
		AND D.KeyField2 = A.KeyField2
		AND D.KeyField3 = A.KeyField3		
WHERE D.mapJobID = @intJobID
	AND D.mapDirectionFlag = 0	
	AND D.mapErrorCode IS NULL
	AND D.mapActionCode = 'C'
	AND D.Field1 = 'DCP'

--New Records
INSERT INTO DataIOGeneric_5 
	([mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,[mapRecordType]            
	,[mapActionCode]            
	,[mapErrorCode]            
	          
	,[KeyField1]            
	,[KeyField2]            
	,[KeyField3]            
	,[Field1]
	,[Field2]
	,[Field3]
	,[Field4]
	,[Field5]
	,[Field6]
	,[Field7]
	,[Field8]
	,[Field9]
	,[Field10]
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field23])
SELECT DISTINCT @intJobID							-- [mapJobID]            
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'DCP'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,D.KeyField1
	,D.KeyField2
	,D.KeyField3
	,D.Field1
	,D.Field2
	,D.Field3
	,D.Field4
	,D.Field5
	,D.Field6
	,D.Field7
	,D.Field8
	,D.Field9
	,D.Field10
	,D.Field11
	,D.Field12
	,D.Field13
	,D.Field14
	,D.Field15
	,D.Field16
	,D.Field23
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
	AND D.mapDirectionFlag = 0	
	AND D.mapErrorCode IS NULL
	AND D.mapActionCode = 'N'
	AND D.Field1 = 'DCP'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Create DOP Records Displaying Only Fields that Have Changed
*************************************************************************/ 
SET  @varLogMsg = 'Create DOP Records Displaying Only Fields that Have Changed'

--Changed Records
INSERT INTO DataIOGeneric_5 
	([mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,[mapRecordType]            
	,[mapActionCode]            
	,[mapErrorCode]            
	          
	,[KeyField1]            
	,[KeyField2]            
	,[KeyField3]            
	,[Field1]
	,[Field2]
	,[Field3]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22])
SELECT DISTINCT @intJobID							-- [mapJobID]            
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'DOP'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,D.KeyField1
	,D.KeyField2
	,D.KeyField3
	,D.Field1
	,D.Field2
	,D.Field3
	,CASE WHEN ISNULL(D.Field17,'') = ISNULL(A.Field17,'') THEN '' ELSE D.Field17 END
	,CASE WHEN ISNULL(D.Field18,'') = ISNULL(A.Field18,'') THEN '' ELSE D.Field18 END
	,CASE WHEN ISNULL(D.Field19,'') = ISNULL(A.Field19,'') THEN '' ELSE D.Field19 END
	,CASE WHEN ISNULL(D.Field20,'') = ISNULL(A.Field20,'') THEN '' ELSE D.Field20 END
	,CASE WHEN ISNULL(D.Field21,'') = ISNULL(A.Field21,'') THEN '' ELSE D.Field21 END
	,CASE WHEN ISNULL(D.Field22,'') = ISNULL(A.Field22,'') THEN '' ELSE D.Field22 END
FROM DataIOGenericBAS D
INNER JOIN ArchiveDataIOGenericBAS A
		ON D.mapJobID = A.mapJobID
		AND D.KeyField1 = A.KeyField1
		AND D.KeyField2 = A.KeyField2
		AND D.KeyField3 = A.KeyField3		
WHERE D.mapJobID = @intJobID
	AND D.mapDirectionFlag = 0	
	AND D.mapErrorCode IS NULL
	AND D.mapActionCode = 'C'
	AND D.Field1 = 'DOP'

--New Records
INSERT INTO DataIOGeneric_5 
	([mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,[mapRecordType]            
	,[mapActionCode]            
	,[mapErrorCode]            
	          
	,[KeyField1]            
	,[KeyField2]            
	,[KeyField3]            
	,[Field1]
	,[Field2]
	,[Field3]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22])
SELECT DISTINCT @intJobID							-- [mapJobID]            
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'DOP'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,D.KeyField1
	,D.KeyField2
	,D.KeyField3
	,D.Field1
	,D.Field2
	,D.Field3
	,D.Field17
	,D.Field18
	,D.Field19
	,D.Field20
	,D.Field21
	,D.Field22
FROM DataIOGenericBAS D
WHERE D.mapJobID = @intJobID
	AND D.mapDirectionFlag = 0	
	AND D.mapErrorCode IS NULL
	AND D.mapActionCode = 'N'
	AND D.Field1 = 'DOP'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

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

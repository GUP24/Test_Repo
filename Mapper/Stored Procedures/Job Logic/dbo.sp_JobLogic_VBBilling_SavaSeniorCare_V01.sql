CREATE PROCEDURE stage.sp_JobLogic_VBBilling_SavaSeniorCare_V01
(  
	@intClientID		as int,   
	@intJobID			as int,
	@intSystemID		as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)  

AS

/******************************************************************  
Purpose	:	This Proc will perform JobLogic for the SavaSeniorCare
			V01
		   
Inputs	:	mapClientID
			mapJobID
			mapSystemID
			mapJobRunLogID
			mapDirectionFlag

Returns	:	None

Authors	:	Jeremy Gannaway			02/08/2012

History	:

Notes	:

DECLARE @intClientID	  	int   
DECLARE	@intJobID    		int
DECLARE	@intSystemID		int
DECLARE	@intJobRunLogID		int
DECLARE	@intTestMode  		int
DECLARE	@intAuditMode  		int
DECLARE	@intTrackChanges	int

SET	@intClientID	=	50022
SET	@intJobID    	=	1910
SET	@intSystemID	=	3
SET	@intJobRunLogID	=	-1
SET	@intTestMode  	=	1
SET	@intAuditMode  	=	0
SET	@intTrackChanges=	0

EXEC sp_JobLogic_VBBilling_SavaSeniorCare_V01	@intClientID, 
												@intJobID, 
												@intSystemID, 
												@intJobRunLogID, 
												@intTestMode, 
												@intAuditMode, 
												@intTrackChanges
*******************************************************************/  
  
DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)
DECLARE	@vcRegValue			varchar(255)

SET @varSPName = 'sp_JobLogic_VBBilling_SavaSeniorCare_V01'

/*************************************************************************
 Create Header Record
*************************************************************************/ 

SET  @varLogMsg = 'Create Header Record'

INSERT INTO DataIOGenericVBBilling 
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
	,[Field7])
SELECT  @intJobID									-- [mapJobID]      
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'HDR'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,'HDR'											-- KeyField1
	,'HDR'											-- KeyField2
	,'HDR'											-- KeyField3
	,'HDR'
	,'000010432'
	,'SavaSeniorCare Administrative Services, LLC'
	,'BPA'
	,CONVERT(varchar, GETDATE(), 112)
	,(	SELECT CASE 
			WHEN Value = '0' THEN 'Full File'
			WHEN Value = '1' THEN 
				CASE WHEN (SELECT Value FROM mapJobsRegistry WHERE mapJobsID = @intJobID AND KeyValue = 'VBChangesOnly') = '1' THEN 'Changes File'
				ELSE 'Full File'
				END
			END
		FROM mapJobsRegistry
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'VBUseChangeView'  )
	,NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END					

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Create Trailer Record
*************************************************************************/ 

SET  @varLogMsg = 'Create Trailer Record'


INSERT INTO DataIOGenericVBBilling 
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
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22]
	,[Field23]
	,[Field24]
	,[Field25]
	,[Field26]
	,[Field27]
	,[Field28]
	,[Field29])
SELECT  @intJobID									-- [mapJobID]      
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'TRL'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,'TRL'											-- KeyField1
	,'TRL'											-- KeyField2
	,'TRL'											-- KeyField3
	,'TRL'
	,'000010432'
	,NULL
	,(	SELECT RIGHT(REPLICATE('0',10) + CONVERT(varchar, COUNT(*) + 2), 10)
		FROM DataIOGenericVBBilling
		WHERE mapJobID = @intJobID
			AND mapRecordType = 'DTL'	
			AND mapDirectionFlag = 0
			AND mapErrorCode IS NULL  )
	,NULL
	,REPLICATE('0',10)
	,NULL
	,(	SELECT RIGHT(REPLICATE('0',10) + CONVERT(varchar, COUNT(*)), 10)
		FROM DataIOGenericVBBilling
		WHERE mapJobID = @intJobID
			AND mapRecordType = 'DTL'	
			AND mapDirectionFlag = 0
			AND mapErrorCode IS NULL  )
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL
	,REPLICATE('0',10)
	,NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END					

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

RETURN  
  
ERRORHANDLER:  
--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	
  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error - There was a problem inserting DataIOMemberCoverage records. '  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN
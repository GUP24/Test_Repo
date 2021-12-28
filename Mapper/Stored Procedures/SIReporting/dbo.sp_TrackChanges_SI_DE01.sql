CREATE PROCEDURE stage.sp_TrackChanges_SI_DE01
(
	@intClientID	 as int,
	@intJobID		 as int,
	@intJobRunLogID	 as int,
	@intTestMode	 as int,    
	@intAuditMode	 as int,
	@intTrackChanges as int
)

AS

/*************************************************************************
Purpose :	Custom track change logic for SI DE01
Inputs	:	
Returns	:	None
Created	:	08/01/2013
History	:	

*************************************************************************/
DECLARE	@varMessage varchar(255)
DECLARE	@varSPName varchar(50) = 'sp_TrackChanges_SI_DE01'
DECLARE @varLogMsg varchar(255)

DECLARE @vcRegValue varchar(255)

BEGIN TRY

/*************************************************************************
 Move/Mark Changed Fields for Changed Records
*************************************************************************/
SET @varLogMsg = 'Move/Mark Changed Fields for Changed Records'

INSERT INTO DataIOGeneric_1 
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
	,[Field21])	
SELECT DISTINCT D.mapJobID							-- [mapJobID]            
	,D.mapJobRunLogID								-- [mapJobRunLogID]            
	,D.mapDirectionFlag								-- [mapDirectionFlag]            
	,D.mapSystemID									-- [mapSystemID]            
	,D.mapClientID									-- [mapClientID]            
	,D.mapRecordType								-- [mapRecordType]            
	,D.mapActionCode								-- [mapActionCode]            
	,D.mapErrorCode									-- [mapErrorCode]
	
	,D.KeyField1
	,D.KeyField2
	,D.KeyField3
	,CASE WHEN ISNULL(D.Field1,'') <> ISNULL(A.Field1,'') THEN ISNULL(D.Field1,'') + '*****' ELSE D.Field1 END
	,CASE WHEN ISNULL(D.Field2,'') <> ISNULL(A.Field2,'') THEN ISNULL(D.Field2,'') + '*****' ELSE D.Field2 END
	,CASE WHEN ISNULL(D.Field3,'') <> ISNULL(A.Field3,'') THEN ISNULL(D.Field3,'') + '*****' ELSE D.Field3 END
	,CASE WHEN ISNULL(D.Field4,'') <> ISNULL(A.Field4,'') THEN ISNULL(D.Field4,'') + '*****' ELSE D.Field4 END
	,CASE WHEN ISNULL(D.Field5,'') <> ISNULL(A.Field5,'') THEN ISNULL(D.Field5,'') + '*****' ELSE D.Field5 END
	,CASE WHEN ISNULL(D.Field6,'') <> ISNULL(A.Field6,'') THEN ISNULL(D.Field6,'') + '*****' ELSE D.Field6 END
	,CASE WHEN ISNULL(D.Field7,'') <> ISNULL(A.Field7,'') THEN ISNULL(D.Field7,'') + '*****' ELSE D.Field7 END
	,CASE WHEN ISNULL(D.Field8,'') <> ISNULL(A.Field8,'') THEN ISNULL(D.Field8,'') + '*****' ELSE D.Field8 END
	,CASE WHEN ISNULL(D.Field9,'') <> ISNULL(A.Field9,'') THEN ISNULL(D.Field9,'') + '*****' ELSE D.Field9 END
	,CASE WHEN ISNULL(D.Field10,'') <> ISNULL(A.Field10,'') THEN ISNULL(D.Field10,'') + '*****' ELSE D.Field10 END
	,CASE WHEN ISNULL(D.Field11,'') <> ISNULL(A.Field11,'') THEN ISNULL(D.Field11,'') + '*****' ELSE D.Field11 END
	,CASE WHEN ISNULL(D.Field12,'') <> ISNULL(A.Field12,'') THEN ISNULL(D.Field12,'') + '*****' ELSE D.Field12 END
	,CASE WHEN ISNULL(D.Field13,'') <> ISNULL(A.Field13,'') THEN ISNULL(D.Field13,'') + '*****' ELSE D.Field13 END
	,CASE WHEN ISNULL(D.Field14,'') <> ISNULL(A.Field14,'') THEN ISNULL(D.Field14,'') + '*****' ELSE D.Field14 END
	,CASE WHEN ISNULL(D.Field15,'') <> ISNULL(A.Field15,'') THEN ISNULL(D.Field15,'') + '*****' ELSE D.Field15 END
	,CASE WHEN ISNULL(D.Field16,'') <> ISNULL(A.Field16,'') THEN ISNULL(D.Field16,'') + '*****' ELSE D.Field16 END
	,CASE WHEN ISNULL(D.Field17,'') <> ISNULL(A.Field17,'') THEN ISNULL(D.Field17,'') + '*****' ELSE D.Field17 END
	,CASE WHEN ISNULL(D.Field18,'') <> ISNULL(A.Field18,'') THEN ISNULL(D.Field18,'') + '*****' ELSE D.Field18 END
	,CASE WHEN ISNULL(D.Field19,'') <> ISNULL(A.Field19,'') THEN ISNULL(D.Field19,'') + '*****' ELSE D.Field19 END
	,CASE WHEN ISNULL(D.Field20,'') <> ISNULL(A.Field20,'') THEN ISNULL(D.Field20,'') + '*****' ELSE D.Field20 END
	,CASE WHEN ISNULL(D.Field21,'') <> ISNULL(A.Field21,'') THEN ISNULL(D.Field21,'') + '*****' ELSE D.Field21 END
FROM DataIOGeneric_5 D
	INNER JOIN ArchiveDataIOGeneric_5 A
		ON D.mapJobID = A.mapJobID
		AND D.KeyField1 = A.KeyField1
		AND D.KeyField2 = A.KeyField2
		AND D.KeyField3 = A.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapActionCode = 'C'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go

create procedure [dbo].[sp_CustomTrackChange_Corbis_P01_2016]              
(              
 @intClientID  as int,              
 @intJobID   as int,              
 @intJobRunLogID  as int,              
 @intTestMode  as int,              
 @intAuditMode  as int,              
 @intTrackChanges as int              
)              
              
AS              
              
/******************************************************************              
Purpose :               
              
Returns :               
              
Authors : Rebecca Curran  2014-Dec-12              
              
History:  QC #197969 - Richard Collins 2014-Dec-19        
   Fixed issue with ErrorCode 95 referrring to History instead of Archive table        
           
    QC #204002 - Tanner Kibler 2015-Aug-10        
   Added functionality to duplicate rows for persons based in NY who have STD        
         
   QC #204661 - Tanner Kibler 2015-Nov-16      
 Updated Plan codes for the 2016 year.      
              
Notes:              
              
*******************************************************************/              
              
DECLARE @varStoredProc   varchar(200)              
DECLARE @varLogMsg    varchar(500)              
DECLARE @vcRegValue    varchar(255)              
DECLARE @varSPName  varchar(200)              
DECLARE @varMessage  varchar(200)              
DECLARE @iRowCount INT              
/*              
 DECLARE @intClientID  int              
 DECLARE @intJobID   int              
 DECLARE @intJobRunLogID  int              
 DECLARE @intTestMode  int              
 DECLARE @intAuditMode  int              
 DECLARE @intTrackChanges int              
              
 SET  @intClientID  = 7049              
 SET  @intJobID    = 3161              
 SET  @intJobRunLogID  = -1              
 SET  @intTestMode   = 0              
 SET  @intAuditMode  = 0              
 SET  @intTrackChanges = 1              
*/              
              
BEGIN TRY              
SET @varStoredProc = 'sp_CustomTrackChange_Corbis_P01'              
              
IF (@intTrackChanges=1)              
BEGIN              
 /*************************************************************************              
  Update Old Medical PlanID Record              
 *************************************************************************/              
 SET @varLogMsg = 'Update Old Medical PlanID Record'              
               
 UPDATE OldMed              
 SET mapActionCode = 'C',              
  mapErrorCode = NULL,              
  Field10 = CONVERT(VARCHAR, DATEADD(DAY, -1, CONVERT(DATETIME, NewMed.Field9)), 101)              
 FROM DataIOGenericBSWIFT NewMed              
  INNER JOIN DataIOGenericBSWIFT OldMed              
   ON NewMed.mapJobID = OldMed.mapJobID              
   AND NewMed.KeyField1 = OldMed.KeyField1              
   AND NewMed.KeyField3 = OldMed.KeyField3              
 WHERE NewMed.mapJobID = @intJobID              
  AND NewMed.KeyField3 = '99'                
  AND NewMed.mapActionCode = 'A'              
  AND OldMed.mapActionCode = 'T'              
               
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              
               
 /*************************************************************************              
  Map Transaction Type              
 *************************************************************************/              
 SET @varLogMsg = 'Map Transaction Type'              
               
 UPDATE D              
 SET Field2= CASE              
     WHEN mapActionCode IN ('A','C') AND KeyField2 IN ('94537','94539','107767','107768','143934','143935','173881','174170') THEN              
     CASE              
      WHEN CONVERT(DATETIME, Field10) <= DATEADD(dd, 31, CONVERT(DATE, GETDATE())) THEN 'D'              
      ELSE mapActionCode              
     END              
     WHEN mapActionCode IN ('A','C') AND Field10 <> '12/31/9999' THEN 'D'              
     ELSE mapActionCode               
    END              
 FROM DataIOGenericBSWIFT D              
 WHERE D.mapJobID = @intJobID              
  AND D.mapRecordType = 'EE'              
  AND D.mapErrorCode IS NULL              
               
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              
               
 /*************************************************************************              
  Error Out Terms For Full Files              
 *************************************************************************/              
 SET @varLogMsg = 'Error Out Terms For Full Files'              
         
 -- Begin QC #197969        
 --IF((SELECT COUNT(*) FROM ArchiveDataIOGenericBSWIFTHistory WHERE mapJobID = @intJobID) > 0)              
 -- Ensure Archive table is empty rather than whether or not historial records are present        
 IF((SELECT COUNT(*) FROM ArchiveDataIOGenericBSWIFT WHERE mapJobID = @intJobID) = 0)              
 -- END QC #197969        
 BEGIN               
  UPDATE D              
  SET mapErrorCode = 95              
  FROM DataIOGenericBSWIFT D              
  WHERE mapJobID = @intJobID              
   AND mapRecordType = 'EE'              
   AND Field2 = 'D'              
 END              
               
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              
               
 /*************************************************************************              
  Map 378 Fields              
 *************************************************************************/              
 SET @varLogMsg = 'Map 378 Fields'              
              
 UPDATE D              
 SET Field8 = CASE               
     WHEN ElectionTypeCodeCount > 1 THEN '4COR'               
     ELSE ISNULL(C.BenefitPlanType, '4COR')              
     END,              
  Field9 = CONVERT(VARCHAR, CoverageCostChangeDate, 101),              
  Field10 = CONVERT(VARCHAR, DATEADD(DD, 30, CoverageCostChangeDate), 101),              
  Field13 = CASE               
     WHEN ElectionTypeCodeCount > 1 THEN 'Correction'               
     ELSE ISNULL(C.BenefitPlanText, 'Correction')              
     END,              
  mapActionCode = 'C'              
 FROM DataIOGenericBSWIFT D              
  INNER JOIN              
  (              
   SELECT               
     KeyField1              
    ,MAX(ElectionTypeCode) as ElectionTypeCode              
    ,COUNT(DISTINCT(ElectionTypeCode)) as ElectionTypeCodeCount              
    ,MAX(CONVERT(DATETIME, Field9)) as CoverageCostChangeDate              
    ,MAX(CONVERT(DATETIME, Field10)) as CoverageEndDate                  
   FROM DataIOGenericBSWIFT D              
    INNER JOIN DataIOMemberCoverage MC              
     ON D.mapJobID = MC.mapJobID              
     AND D.KeyField1 = MC.MemberID              
     AND D.KeyField2 = MC.PlanID              
     AND D.KeyField3 = MC.BenefitID              
   WHERE D.mapJobID = @intJobID              
    AND D.mapRecordType = 'EE'              
    AND D.mapActionCode IN ('A','C')              
    AND D.mapErrorCode IS NULL              
   GROUP BY KeyField1              
  ) x              
   ON D.KeyField1 = x.KeyField1              
  LEFT JOIN CarCorbis378AdjustmentReasons C              
   ON x.ElectionTypeCode = C.ElectionTypeCode              
 WHERE D.mapJobID = @intJobID              
  AND D.mapRecordType = '378'              
  AND D.mapErrorCode IS NULL              
              
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              
               
 /*************************************************************************          
  Update Trailer Count              
 *************************************************************************/              
 SET @varLogMsg = 'Update Trailer Count'              
               
 UPDATE D              
 SET Field2 = ( SELECT COUNT(*)              
     FROM DataIOGenericBSWIFT              
     WHERE mapJobID = @intJobID                    AND mapActionCode IN ('A','C')              
      AND mapRecordType IN ('EE','378')              
      AND mapErrorCode IS NULL)              
 FROM DataIOGenericBSWIFT D              
 WHERE mapJobID = @intJobID              
  AND mapRecordType = 'T'              
               
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
         
/******************************************************************************        
 Duplicate NY Standard Disability Records        
 QC: 204002        
 Author: Tanner Kibler        
 08/10/2015        
******************************************************************************/        
SET @varLogMsg = 'Duplicate NY Standard Disability Records'        
        
 INSERT INTO DataIOGenericBSWIFT (mapJobID,mapClientID,mapJobRunLogID,mapDirectionFlag,mapSystemID          
  ,mapRecordType, mapActionCode, mapErrorCode,KeyField1, KeyField2, KeyField3, Field1,Field2, Field3, Field4,Field5          
  ,Field6,Field7,Field8,Field9,Field10,Field11,Field12,Field14,Field15,Field16          
  ,Field18,Field19,Field21,Field22,Field23,Field150)          
 SELECT @intJobID,@intClientID, @intJobRunLogID, BS.mapDirectionFlag,BS.mapSystemID,BS.mapRecordType          
   , BS.mapActionCode, BS.mapErrorCode,KeyField1, KeyField2, KeyField3 + '-STD1', Field1,Field2, Field3, Field4,Field5,Field6,Field7          
   ,'STD1' as Field8          
   ,Field9,Field10          
   ,'STD1' as Field11          
   ,'STD US Emps' as Field12          
   ,'STD1' as Field14          
   ,'USEE' as Field15          
   ,Field16,Field18,Field19,Field21,Field22,Field23,Field150          
 FROM DataIOGenericBSWIFT BS          
 INNER JOIN DataIOMember EE on          
   BS.mapJobID = EE.mapJobID          
   and BS.Field4 = EE.SSN          
 INNER JOIN DataIOMemberCoverage COV          
   on COV.mapJobID = BS.mapJobID          
   and COV.MemberID = EE.MemberID          
   and COV.mapJobID = EE.mapJobID          
 where BS.mapJobID = @intJobID          
   and EE.LocationCode = 'New York'          
   and COV.PlanID = '143939'          
   and BS.Field8 like 'ST%'          
   AND BS.mapErrorCode IS NULL          
   AND BS.mapActionCode IN ('A','C')          
   AND BS.mapRecordType IN ('EE','378')         
   and BS.Field4 not in (select Field4 from DataIOGenericBSWIFT bs         
  INNER JOIN DataIOMember EE on          
   BS.mapJobID = EE.mapJobID          
   and BS.Field4 = EE.SSN          
  INNER JOIN DataIOMemberCoverage COV          
   on COV.mapJobID = BS.mapJobID          
   and COV.MemberID = EE.MemberID          
   and COV.mapJobID = EE.mapJobID        
  where bs.mapJobID = @intJobID         
   and EE.LocationCode = 'New York'          
   and COV.PlanID = '143939'        
   and BS.Field8 like 'ST%'        
   GROUP BY BS.Field4        
   HAVING COUNT(BS.Field4) > 1)          
           
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg         
        
-- End QC: 204002          
              
END              
              
END TRY              
BEGIN CATCH              
   --Get the SP Name              
   SELECT @varSPName = OBJECT_NAME(@@PROCID)              
              
   -- Store the Error Message in the var              
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)          
              
   --This will Raise the Error with the SP Name :: Error Message Set Above              
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')              
              
   /*************************************************************************              
    Log Error and Conclude Job Logging to mapDataProcessorMonitor              
    *************************************************************************/              
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0              
              
   RAISERROR(@varMessage, 16, 1)              
END CATCH;         

go
dba.stagetodbo
go

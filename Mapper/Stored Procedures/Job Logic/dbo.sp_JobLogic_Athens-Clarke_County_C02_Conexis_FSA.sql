--EXEC DBA.STAGETODBO  

CREATE PROCEDURE [stage].[sp_JobLogic_AthensClarkeCounty_C02_Conexis_FSA]      

      (      

       @intClientID     as int,      

       @intJobID  as int,      

       @intSystemID  as int,      

       @intJobRunLogID  as int,      

       @intTestMode     as int,      

       @intAuditMode    as int,      

       @intTrackChanges as int       

      )  

  

AS  

  

/******************************************************************  

Purpose : This proc will run job-specific logic  

    

Returns :   None  

  

Authors : Bobby Viall   05/27/2013  

  

History : P Killalea	06/11/2014

		  Updated PlanID 93369 to 122805 for QC#192989  

		  P Killalea	06/12/2015

		  Updated PlanID 122805 to 162986 for QC#203251 
		  Updated PlanID 93637 to 161505 for QC#203251 

  

Notes :  

  

*******************************************************************/  

  

DECLARE @intError    int  

DECLARE @varMessage    varchar(255)  

DECLARE @varSPName    varchar(50)  

DECLARE @varStoredProc   varchar(200)  

DECLARE @varLogMsg    varchar(200)  

  

  

SET NOCOUNT ON  

  

SET @varStoredProc = 'sp_JobLogic_AthensClarkeCounty_C02_Conexis_FSA'  

  

  

/*************************************************************************  

  Additional Mapping (if any)  

*************************************************************************/  

SET @varLogMsg = 'ActionCode = 69'  

  

INSERT INTO DataIOGenericBSWIFT  

  (mapDataChangeDate, mapJobID, mapJobRunLogID, mapDirectionFlag, mapSystemID, mapClientID, mapRecordType, KeyField1, KeyField2, KeyField3, Field1, Field2, Field6)  

SELECT GetDate(), @intJobID, @intJobRunLogID, '0', @intSystemID, @intClientID, 'D', ME.MemberID, '69', '69', '58-1911146', '69', ME.SSN  

FROM DataIOMember ME  

WHERE ME.mapJobID   = @intJobID   

 AND ME.RelationCode  = 1  

 AND ME.MemberID   IN (SELECT mca.MemberID  

        FROM DataIOMemberCoverage mca  

        INNER JOIN DataIOMemberCoverage mcb  

         ON mca.mapJobID = mcb.mapJobID  

         AND mca.MemberID = mcb.MemberID  

         AND mca.PlanID IN (93364,93365,93628,93631,161505,93368)  --QC#203251

         AND mcb.PlanID IN (162986)  --QC#203251

        WHERE mca.mapJobID = @intJobID)  

  

DECLARE  @MemberID int, @recordCount int, @recordPosition int   

DECLARE  @PlanID int, @iRank int  

  

CREATE TABLE #tmpMember(recordPosition int identity(1,1), MemberID int)  

CREATE TABLE #tmpPlan(MemberID int, PlanID int, iRank int)  

  

INSERT INTO #tmpMember(MemberID)  

 SELECT  DISTINCT KeyField1  

 FROM  DataIOGenericBSWIFT   

 WHERE  mapJobID = @intJobID  

  AND KeyField2 = '69'  

 ORDER BY KeyField1  

   

INSERT INTO #tmpPlan(MemberID, PlanID, iRank)   

 SELECT  MemberID, PlanID, RANK() OVER (PARTITION BY MemberID ORDER BY MemberID, PlanID) AS Rank  

 FROM  DataIOMemberCoverage   

 WHERE  mapJobID = 2994  

  AND PlanID  IN (93364,93365,93628,93631,161505,93368)  --QC#203251

 ORDER BY MemberID, PlanID  

  

SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpMember  

  

WHILE (@recordPosition <= @recordCount)  

 BEGIN  

  SELECT @MemberID = MemberID  

  FROM #tmpMember  

  WHERE recordPosition = @recordPosition  

  

  UPDATE do  

  SET  Field44   = CASE mc.PlanID  

          WHEN 93364 THEN 'BCBSPOS'  

          WHEN 93365 THEN 'BCBSPOS'  

          WHEN 93628 THEN 'BCBSPOS'  

          WHEN 93631 THEN 'BCBSPOS'  

          WHEN 161505 THEN 'BCBSPOS'  --QC#203251

          WHEN 93368 THEN 'BCBSVIS'  

         END,  

    Field45   = NULL,  

    Field46   = mc.CoverageBeginDate,  

    Field47   = mc.CoverageEndDate,  

    Field84   = NULL,  

    Field87   = NULL,  

    Field89   = NULL   

  FROM DataIOGenericBSWIFT do  

  INNER JOIN #tmpPlan tmp  

   ON tmp.MemberID = do.KeyField1    

  INNER JOIN DataIOMemberCoverage mc  

   ON mc.mapJobID  = do.mapJobID  

   AND mc.MemberID  = tmp.MemberID  

   AND mc.PlanID  = tmp.PlanID  

   AND tmp.iRank  = 1  

  WHERE do.mapJobID  = @intJobID  

   AND do.mapErrorCode IS NULL  

   AND do.Field2  = '69'  

   AND do.KeyField2 = '69'  

   AND do.KeyField1 = @MemberID  

     

  UPDATE do  

  SET  Field52   = CASE mc.PlanID  

          WHEN 93364 THEN 'BCBSPOS'  

          WHEN 93365 THEN 'BCBSPOS'  

          WHEN 93628 THEN 'BCBSPOS'  

          WHEN 93631 THEN 'BCBSPOS'  

          WHEN 161505 THEN 'BCBSPOS'  --QC#203251

          WHEN 93368 THEN 'BCBSVIS'  

         END,  

    Field54   = mc.CoverageBeginDate,  

    Field55   = mc.CoverageEndDate   

  FROM DataIOGenericBSWIFT do  

  INNER JOIN #tmpPlan tmp  

   ON tmp.MemberID = do.KeyField1    

  INNER JOIN DataIOMemberCoverage mc  

   ON mc.mapJobID  = do.mapJobID  

   AND mc.MemberID  = tmp.MemberID  

   AND mc.PlanID  = tmp.PlanID  

   AND tmp.iRank  = 2  

  WHERE do.mapJobID  = @intJobID  

   AND do.mapErrorCode IS NULL  

   AND do.Field2  = '69'  

   AND do.KeyField2 = '69'  

   AND do.KeyField1 = @MemberID  

      

  UPDATE do  

  SET  Field60   = CASE mc.PlanID  

          WHEN 93364 THEN 'BCBSPOS'  

          WHEN 93365 THEN 'BCBSPOS'  

          WHEN 93628 THEN 'BCBSPOS'  

          WHEN 93631 THEN 'BCBSPOS'  

          WHEN 161505 THEN 'BCBSPOS'  --QC#203251

          WHEN 93368 THEN 'BCBSVIS'  

         END,  

    Field62   = mc.CoverageBeginDate,  

    Field63   = mc.CoverageEndDate   

  FROM DataIOGenericBSWIFT do  

  INNER JOIN #tmpPlan tmp  

   ON tmp.MemberID = do.KeyField1    

  INNER JOIN DataIOMemberCoverage mc  

   ON mc.mapJobID  = do.mapJobID  

   AND mc.MemberID  = tmp.MemberID  

   AND mc.PlanID  = tmp.PlanID  

   AND tmp.iRank  = 3  

  WHERE do.mapJobID  = @intJobID  

   AND do.mapErrorCode IS NULL  

   AND do.Field2  = '69'  

   AND do.KeyField2 = '69'  

   AND do.KeyField1 = @MemberID  

      

  UPDATE do  

  SET  Field68   = CASE mc.PlanID  

          WHEN 93364 THEN 'BCBSPOS'  

          WHEN 93365 THEN 'BCBSPOS'  

          WHEN 93628 THEN 'BCBSPOS'  

          WHEN 93631 THEN 'BCBSPOS'  

          WHEN 161505 THEN 'BCBSPOS'  --QC#203251

          WHEN 93368 THEN 'BCBSVIS'  

         END,  

    Field70   = mc.CoverageBeginDate,  

    Field71   = mc.CoverageEndDate   

  FROM DataIOGenericBSWIFT do  

  INNER JOIN #tmpPlan tmp  

   ON tmp.MemberID = do.KeyField1    

  INNER JOIN DataIOMemberCoverage mc  

   ON mc.mapJobID  = do.mapJobID  

   AND mc.MemberID  = tmp.MemberID  

   AND mc.PlanID  = tmp.PlanID  

   AND tmp.iRank  = 4  

  WHERE do.mapJobID  = @intJobID  

   AND do.mapErrorCode IS NULL  

   AND do.Field2  = '69'  

   AND do.KeyField2 = '69'  

   AND do.KeyField1 = @MemberID  

      

  UPDATE do  

  SET  Field76   = CASE mc.PlanID  

          WHEN 93364 THEN 'BCBSPOS'  

          WHEN 93365 THEN 'BCBSPOS'  

          WHEN 93628 THEN 'BCBSPOS'  

          WHEN 93631 THEN 'BCBSPOS'  

          WHEN 161505 THEN 'BCBSPOS'  --QC#203251

          WHEN 93368 THEN 'BCBSVIS'  

         END,  

    Field78   = mc.CoverageBeginDate,  

    Field79   = mc.CoverageEndDate   

  FROM DataIOGenericBSWIFT do  

  INNER JOIN #tmpPlan tmp  

   ON tmp.MemberID = do.KeyField1    

  INNER JOIN DataIOMemberCoverage mc  

   ON mc.mapJobID  = do.mapJobID  

   AND mc.MemberID  = tmp.MemberID  

   AND mc.PlanID  = tmp.PlanID  

   AND tmp.iRank  = 5  

  WHERE do.mapJobID  = @intJobID  

   AND do.mapErrorCode IS NULL  

   AND do.Field2  = '69'  

   AND do.KeyField2 = '69'  

   AND do.KeyField1 = @MemberID  

  

  SET @recordPosition = @recordPosition + 1  

 END  

  

DROP TABLE #tmpMember  

DROP TABLE #tmpPlan  

  

IF @@ERROR != 0   

 BEGIN  

  SET  @intError = 10  

  GOTO  ERRORHANDLER  

 END  

  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

  

               

DECLARE @vcRegValue varchar(255)  

  

EXEC sp_mapGetDBRegValue @intClientID,                 

       @intJobID,                 

       'PlanYearEndDate',                

       @vcRegValue OUTPUT  

  

SET @varLogMsg = 'ActionCode = 67'  

  

UPDATE do  

SET  Field2   = '67',  

  Field3   = NULL,  

  Field4   = NULL,  

  Field5   = NULL,  

  Field8   = NULL,  

  Field11   = NULL,  

  Field12   = NULL,  

  Field13   = NULL,  

  Field14   = NULL,  

  Field15   = NULL,  

  Field16   = NULL,  

  Field17   = NULL,  

  Field18   = NULL,  

  Field19   = NULL,  

  Field20   = NULL,  

  Field21   = NULL,  

  Field22   = NULL,  

  Field23   = NULL,  

  Field24   = NULL,  

  Field25   = NULL,  

  Field31   = mc.CoverageEndDate,  

  Field33   = '77',  

  Field47   = mc.CoverageEndDate,  

  Field48   = NULL,  

  Field84   = NULL,  

  Field87   = NULL,  

  Field89   = NULL  

FROM DataIOGenericBSWIFT do  

INNER JOIN DataIOMemberCoverage mc  

 ON mc.mapJobID   = do.mapJobID  

 AND mc.MemberID   = do.KeyField1  

 AND mc.PlanID   = do.KeyField2  

WHERE do.mapJobID   = @intJobID  

 AND do.mapErrorCode  IS NULL  

 AND do.Field2   = '60'  

 AND mc.PlanID   = 162986  --QC#203251

 AND mc.CoverageEndDate < ISNULL(@vcRegValue, '12/31/9999')  

  

IF @@ERROR != 0   

 BEGIN  

  SET  @intError = 10  

  GOTO  ERRORHANDLER  

 END  

  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

  

  

SET @varLogMsg = 'ActionCode = 66'  

  

UPDATE do  

SET  Field2    = '66',  

  Field31    = mc.CoverageBeginDate,  

  Field33    = CASE  

         WHEN mc.ElectionTypeCode IN (3,23,105)     THEN '73'  

         WHEN mc.ElectionTypeCode IN (18,101,50,102)    THEN '74'  

         WHEN mc.ElectionTypeCode IN (17,35,100,114)    THEN '75'  

         WHEN mc.ElectionTypeCode IN (5,22,36,47,107,108,109) THEN '76'  

         WHEN mc.ElectionTypeCode IN (28)      THEN '77'  

         WHEN mc.ElectionTypeCode IN (4,25,37,103,104)   THEN '80'  

         WHEN mc.ElectionTypeCode IN (6)       THEN '81'  

        END,  

  Field46    = mc.CoverageBeginDate,  

  Field47    = NULL,  

  Field84    = NULL  

FROM DataIOGenericBSWIFT do  

INNER JOIN DataIOMemberCoverage mc  

 ON mc.mapJobID   = do.mapJobID  

 AND mc.MemberID   = do.KeyField1  

 AND mc.PlanID   = do.KeyField2  

WHERE do.mapJobID   = @intJobID  

 AND do.mapErrorCode  IS NULL  

 AND do.Field2   = '60'  

 AND mc.PlanID   = 162986  --QC#203251

 AND mc.ElectionTypeCode IN (3,23,105,18,101,50,102,17,35,100,114,5,22,36,47,107,108,109,28,4,25,37,103,104,6)  

  

UPDATE do  

SET  Field2    = '66',  

  Field31    = mc.CoverageBeginDate,  

  Field33    = '78',  

  Field46    = mc.CoverageBeginDate,  

  Field47    = NULL,  

  Field84    = NULL  

FROM DataIOGenericBSWIFT do  

INNER JOIN DataIOMemberCoverage mc  

 ON mc.mapJobID   = do.mapJobID  

 AND mc.MemberID   = do.KeyField1  

 AND mc.PlanID   = do.KeyField2  

INNER JOIN ArchiveDataIOGenericBSWIFT ado  

 ON ado.mapJobID  = do.mapJobID  

 AND ado.KeyField1  = do.KeyField1  

 AND ado.KeyField2  = do.KeyField2  

WHERE do.mapJobID   = @intJobID  

 AND do.mapErrorCode  IS NULL  

 AND do.Field2   = '60'  

 AND do.KeyField2  = 162986  --QC#203251

 AND do.Field87   != ado.Field87  

  

IF @@ERROR != 0   

 BEGIN  

  SET  @intError = 10  

  GOTO  ERRORHANDLER  

 END  

  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

  

  

/*************************************************************************  

BUSINESS RULE  

*************************************************************************/  

SET @varLogMsg = 'Business Rules'  

  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field13',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field14',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field28',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field29',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field31',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field32',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field34',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field35',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field39',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field40',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field41',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field42',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field46',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field47',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field54',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field55',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field62',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field63',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field70',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field71',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field78',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field79',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field84',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field85',  101,  0  

EXEC sp_br_DataIO_ChangeDateFormat  @intClientID, @intJobID, 'DataIOGenericBSWIFT', 'Field86',  101,  0  

  

  

IF @@ERROR != 0   

 BEGIN  

  SET  @intError = 10  

  GOTO  ERRORHANDLER  

 END  

  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

  

  

RETURN  

  

  

ERRORHANDLER:  

 --Get the SP Name from the SysObjects Table  

 SELECT @varSPName = Name  

 FROM SysObjects  

 WHERE ID = @@PROCID  

  

 -- Store the Error Message in the var  

 SELECT @varMessage =   

  CASE @intError  

   WHEN 10 THEN 'Error at ' + @varLogMsg  

   ELSE 'General Error at #' + Cast(@intError as varchar)  

  END  

  

 --This will Raise the Error with the SP Name :: Error Message Set Above  

 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  

   

 /*************************************************************************  

  Log Error and Conclude Job Logging to mapDataProcessorMonitor  

 *************************************************************************/  

 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0  

   

   

 RAISERROR(@varMessage, 16, 1)  

  

 RETURN  

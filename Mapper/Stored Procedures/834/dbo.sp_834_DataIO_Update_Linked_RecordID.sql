CREATE PROCEDURE stage.sp_834_DataIO_Update_Linked_RecordID  
        (  
        @intClientID      int,   
        @intJobID       int,  
        @intStartingLoop    int,  
        @intReCurse      int = 0,  
        @intJoinAllOnAdditionalInfo  int = 0,  
        @intPrintSQLOnly     int = 0  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will update linked RecordIDs  
  
Inputs  :   ClientID  
   JobID  
    
Returns :   None  
  
Authors :	Bobby Viall   10/06/2010  
  
History :	Bobby Viall   03/25/2011  
				Added call to registry key CurrentJobRunLogID  
				Added DataProcessorMonitor logging via sp_dp_LogDataProcessorState  
				Removed cursors  
			Bobby Viall   09/27/2011  
				Tightened the joins by adding OptionBAFFCode 
			Bobby Viall   10/14/2011  
				Added 'Error out duplicate member-level records'
			Bobby Viall   10/14/2011  
				Removed 'AND IncludeInFile = 1' from 'Update families spanning more than one ST loop' to accomodate double INS records
  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError   int  
DECLARE @varMessage   varchar(255)  
DECLARE @varSPName   varchar(50)  
DECLARE @varLogMsg   varchar(500)  
  
DECLARE @intLoopID   int  
DECLARE @intProcessFlag  int  
DECLARE @intSegmentID  int  
  
DECLARE @intTempLoopID  int  
DECLARE @intTempSegmentID int  
DECLARE @varTableA   varchar(255)  
DECLARE @varTableB   varchar(255)  
DECLARE @varSQL    varchar(5000)  
DECLARE @varJoin   varchar(1000)  
DECLARE @varSetST   varchar(100)  
  
DECLARE @tinyJMemberID   tinyint  
DECLARE @tinyJProductID   tinyint  
DECLARE @tinyJAdditionalInfo tinyint  
DECLARE @tinyJLoopRepeatCount tinyint  
  
DECLARE @numIsaRecordID  numeric  
DECLARE @numGsRecordID  numeric  
DECLARE @numStRecordID  numeric  
DECLARE @numParentRecordID numeric  
  
DECLARE @varTempUID  varchar(50)  
DECLARE @intINSCount int  
DECLARE @MAXINS   int    
  
DECLARE @vcRegValue   varchar(255)   
DECLARE @intJobRunLogID  int  
  
  
SET @varSPName = 'sp_834_DataIO_Update_Linked_RecordID'  
    
    
EXEC sp_mapGetDBRegValue @intClientID,     
       @intJobID,     
       'CurrentJobRunLogID',    
       @vcRegValue OUTPUT    
           
SET  @intJobRunLogID = @vcRegValue  
  
  
  
SET @MAXINS   = 10000  
SET @intProcessFlag = 0  
SET @varTempUID  = NEWID() --We do not need the cast because it is invalid to do so  
  
SET @varLogMsg = 'Temp Table: List of loops'  
  
DECLARE @recordCountLoop int, @recordPositionLoop int  
CREATE TABLE #tmpLoop(recordPositionLoop int identity(1,1), mapLoopID int)  
  
INSERT INTO #tmpLoop(mapLoopID)  
--DECLARE CsrLoop CURSOR FAST_FORWARD FOR  
 SELECT L.mapLoopID  
 FROM    mapLoop L  
 INNER JOIN mapJobsLoop JL   
  ON L.mapLoopID = JL.mapLoopID  
 WHERE mapJobsID = @intJobID  
 ORDER BY ProcessOrder  
  
--SET NOCOUNT ON  
  
--OPEN CsrLoop  
  
--FETCH NEXT FROM CsrLoop INTO @intLoopID  
  
--WHILE (@@fetch_status <> -1)  
--BEGIN  
    --IF (@@FETCH_STATUS <> -2)  
   
SELECT @recordCountLoop = count(*), @recordPositionLoop = 1 FROM #tmpLoop  
      
WHILE (@recordPositionLoop <= @recordCountLoop)  
    BEGIN  
  SELECT @intLoopID   = mapLoopID   
  FROM #tmpLoop  
  WHERE recordPositionLoop = @recordPositionLoop  
  /********************************************************************************************************  
   Check to see if we are at or greater than the minimum Loop ID.  
   It is done this way vs. in the main cursor in case the loop IDs are out of "Process Order"  
  ********************************************************************************************************/  
  IF @intLoopID = @intStartingLoop  
   SET @intProcessFlag = 1  
  
  IF @intLoopID BETWEEN 208 AND 219  
  --IF @intProcessFlag = 1  
   BEGIN  
    /************************************************************  
     Open the list of Segments for the specified Loop  
    ************************************************************/  
    SET @varLogMsg = 'Temp Table: List of segments for LoopID = ' + CAST(@intLoopID AS varchar)   
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
      
    DECLARE @recordCountSegment int, @recordPositionSegment int  
    CREATE TABLE #tmpSegment(recordPosition int identity(1,1), mapSegmentID int)  
  
    INSERT INTO #tmpSegment(mapSegmentID)  
     SELECT S.mapSegmentID  
     FROM    mapLoopSegment S  
     INNER JOIN mapJobsSegment JS   
      ON S.mapSegmentID = JS.mapSegmentID  
     WHERE   mapJobsID  = @intJobID  
      AND mapLoopID  = @intLoopID  
     ORDER BY ProcessOrder  
  
    --DECLARE CsrSegment CURSOR FAST_FORWARD FOR  
    -- SELECT S.mapSegmentID  
    -- FROM    mapLoopSegment S  
    -- INNER JOIN mapJobsSegment JS   
    --  ON S.mapSegmentID = JS.mapSegmentID  
    -- WHERE   mapJobsID  = @intJobID  
    --  AND mapLoopID  = @intLoopID  
    -- ORDER BY ProcessOrder  
  
    --SET NOCOUNT ON  
  
    --OPEN CsrSegment  
  
    --FETCH NEXT FROM CsrSegment INTO @intSegmentID  
      
    --IF @@ERROR != 0   
    -- BEGIN  
    --  SET @intError = 1  
    --  GOTO ERRORHANDLER  
    -- END  
  
    --WHILE (@@fetch_status <> -1)  
  
    SELECT @recordCountSegment = count(*), @recordPositionSegment = 1 FROM #tmpSegment  
  
    WHILE (@recordPositionSegment <= @recordCountSegment)  
     BEGIN  
      SELECT @intSegmentID = mapSegmentID   
      FROM #tmpSegment  
      WHERE recordPosition = @recordPositionSegment  
       
      SET @varLogMsg = 'SegmentID = ' + CAST(@intSegmentID AS varchar)   
      EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
        
      --IF (@@FETCH_STATUS <> -2)  
      BEGIN  
       -- See if it is the first Segment in the Loop  
       IF Exists ( SELECT *  
          FROM mapLoopSegment  
          WHERE @intSegmentID IN  
            (   
             SELECT TOP 1 mapSegmentID  
             FROM mapLoopSegment  
             WHERE mapLoopID = @intLoopID  
            )  
          )  
        BEGIN  
         -- Pull the First Segment from the Prior Loop to Update the Values  
         SELECT DISTINCT @intTempLoopID = L.ParentLoopID  
         FROM mapLoopSegment LS  
         INNER JOIN mapLoop L   
          ON LS.mapLoopID   = L.mapLoopID  
         WHERE LS.mapSegmentID   = @intSegmentID  
  
         SELECT TOP 1 @intTempSegmentID = mapSegmentID  
         FROM mapLoopSegment  
         WHERE mapLoopID    = @intTempLoopID  
         ORDER BY ProcessOrder  
        END  
       ELSE  
        BEGIN  
         -- If NOT the first segment in the Loop, use the info from the first segment in this Loop  
         SELECT TOP 1 @intTempSegmentID = mapSegmentID  
         FROM mapLoopSegment  
         WHERE mapLoopID    = @intLoopID  
         ORDER BY ProcessOrder  
        END  
  
       /************************************  
        Update the Table  
       ************************************/  
       --Get the Table Names  
       SELECT @varTableA    = TableName,  
         @tinyJMemberID   = JoinMapperID,  
         @tinyJProductID   = JoinProductBAFFCode,  
         @tinyJAdditionalInfo = JoinAdditionalInformation,  
         @tinyJLoopRepeatCount = JoinLoopRepeatCount  
       FROM mapSegment S  
       INNER JOIN mapTables T   
        ON S.mapTablesID   = T.mapTablesID  
       WHERE mapSegmentID   = @intSegmentID  
  
       SELECT @varTableB  = TableName  
       FROM mapSegment S  
       INNER JOIN mapTables T   
        ON S.mapTablesID = T.mapTablesID  
       WHERE mapSegmentID = @intTempSegmentID  
  
       --Get the Join Field to Use  
       SET @varJoin = ''  
  
       IF @tinyJMemberID   = 1  
        SET @varJoin = @varJoin + ' AND ISNULL(A.MemberID,''' + @varTempUID + ''') = ISNULL(B.MemberID,''' + @varTempUID + ''') AND ISNULL(A.OptionBAFFCode,'''') = ISNULL(B.OptionBAFFCode,'''') '  
       IF  @tinyJProductID   = 1  
        SET @varJoin = @varJoin + ' AND ISNULL(A.ProductBAFFCode,'''') = ISNULL(B.ProductBAFFCode,'''') '  
       IF @tinyJAdditionalInfo = 1  
        SET @varJoin = @varJoin + ' AND ISNULL(A.AdditionalInformation,'''') = ISNULL(B.AdditionalInformation,'''') '  
       IF  @tinyJLoopRepeatCount = 1  
        SET @varJoin = @varJoin + ' AND ISNULL(A.LoopRepeatCount,'''') = ISNULL(B.LoopRepeatCount,'''') '  
       IF (@tinyJAdditionalInfo = 0 AND @intJoinAllOnAdditionalInfo = 1)  
        SET @varJoin = @varJoin + ' AND ISNULL(A.AdditionalInformation,'''') = ISNULL(B.AdditionalInformation,'''') '  
          
          
       IF @intSegmentID = 209 -- This is the INS just after the ST Loop  
        BEGIN  
         SET @varLogMsg = 'Update INS just after the ST Loop'  
         EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
           
         -- SET @varSetST = ' [StRecordID] = B.[RecordID], '  --B.[ParentRecordID], '  
         SET @varSQL = ' UPDATE  A  
             SET  [ParentRecordID] = A.[STRecordID]  
             FROM ' + @varTableA + ' A  
             WHERE A.mapJobID   = ' + CAST(@intJobID as varchar) + '  
              AND A.mapSegmentID  = ' + CAST(@intSegmentID as varchar) + '  
              AND A.STRecordID  IS NOT NULL '  
  
         IF (@intPrintSQLOnly = 1)  
          PRINT (@varSQL)  
         ELSE  
          EXEC (@varSQL)  
           
         IF @@ERROR != 0   
          BEGIN  
           SET @intError = 1  
           GOTO ERRORHANDLER  
          END  
        END  
  
       ELSE  
        BEGIN  
         SET @varSetST = ' [StRecordID] = B.[StRecordID], '  
           
         IF (@intReCurse = 0)  
          BEGIN  
           SET @varLogMsg = 'Update ParentRecordID and STRecordID where ParentRecordID is null'
           EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
           SET @varLogMsg = 'TableA=' + @varTableA + ', TableB=' + @varTableB + ', SegmentID =' + CAST(@intSegmentID as varchar)  + ' TempSegmentID=' + CAST(@intTempSegmentID as varchar)
           EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
           
           SET @varSQL = ' UPDATE  A  
               SET  [ParentRecordID] = B.[RecordID],  
                 [STRecordID]   = B.[STRecordID]  
               FROM ' + @varTableA + ' A  
               INNER JOIN ' + @varTableB + ' B    
                ON A.mapJobID   = B.mapJobID ' + @varJoin + '  
               WHERE A.mapJobID   = ' + CAST(@intJobID as varchar) + '  
                AND A.mapSegmentID  = ' + CAST(@intSegmentID as varchar) + '  
                AND B.mapSegmentID  = ' + CAST(@intTempSegmentID as varchar) + '  
                AND A.ParentRecordID IS NULL '  
  
           IF (@intPrintSQLOnly = 1)  
            PRINT (@varSQL)  
           ELSE  
            EXEC (@varSQL)  
  
           IF @@ERROR != 0   
            BEGIN  
             SET @intError = 1  
             GOTO ERRORHANDLER  
            END  
            
           /*************************************************************************************************  
            If the Parent will not be sent, make sure the child is not flagged to be sent  
           *************************************************************************************************/  
           SET @varLogMsg = 'Mark IncludeInFile flag for child record.'  
           EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
           SET @varLogMsg = 'TableA=' + @varTableA + ', TableB=' + @varTableB + ', SegmentID =' + CAST(@intSegmentID as varchar)  + ' TempSegmentID=' + CAST(@intTempSegmentID as varchar)
           EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
           
           SET @varSQL = ' UPDATE  A  
               SET  [IncludeInFile]  = B.[IncludeInFile]  
               FROM ' + @varTableA + ' A  
               INNER JOIN ' + @varTableB + ' B   
                ON A.mapJobID   = B.mapJobID ' 
                + @varJoin + '  
               WHERE A.mapJobID   = ' + CAST(@intJobID as varchar) + '  
                AND A.mapSegmentID  = ' + CAST(@intSegmentID as varchar) + '  
                AND B.mapSegmentID  = ' + CAST(@intTempSegmentID as varchar) + '  
                AND A.IncludeInFile  = 1  
                AND B.IncludeInFile  != 1 '  
  
           IF (@intPrintSQLOnly = 1)  
            PRINT (@varSQL)  
           ELSE  
            EXEC (@varSQL)  
             
           IF @@ERROR != 0   
            BEGIN  
             SET @intError = 1  
             GOTO ERRORHANDLER  
            END  
  
          END  
         ELSE  
          BEGIN  
           -- Update the ST for a Recurse   
           -- Updated to correct invalid update to DTP/REF in Header of ST/SE loops on recursive call 1/20/2006  
           SET @varLogMsg = 'Update StRecordID for a Recurse'  
           EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
             
           SET @varSQL = ' UPDATE  A  
               SET  [StRecordID]  = B.[StRecordID]  
               FROM ' + @varTableA + ' A  
               INNER JOIN ' + @varTableB + ' B    
                ON A.mapJobID   = B.mapJobID  
                AND A.ParentRecordID = B.RecordID  
               WHERE A.mapJobID   = ' + CAST(@intJobID as varchar) + '  
                AND A.mapLoopID   != 203 '  
  
           IF (@intPrintSQLOnly = 1)  
            PRINT (@varSQL)  
           ELSE  
            EXEC (@varSQL)  
             
           IF @@ERROR != 0   
            BEGIN  
             SET @intError = 1  
             GOTO ERRORHANDLER  
            END  
          END  
        END  
     END  
       
     IF @@ERROR != 0   
      BEGIN  
       SET @intError = 1  
       GOTO ERRORHANDLER  
      END  
         
     --FETCH NEXT FROM CsrSegment INTO @intSegmentID  
     SET @recordPositionSegment = @recordPositionSegment + 1  
    END  
  
    --CLOSE CsrSegment  
    --DEALLOCATE CsrSegment      
    DROP TABLE #tmpSegment  
      
    IF @@ERROR != 0   
     BEGIN  
      SET @intError = 1  
      GOTO ERRORHANDLER  
     END  
   END  
  
  SET @recordPositionLoop = @recordPositionLoop + 1  
    END  
  
--    FETCH NEXT FROM CsrLoop INTO @intLoopID  
--END  
  
--CLOSE CsrLoop  
--DEALLOCATE CsrLoop  
DROP TABLE #tmpLoop  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
IF @intReCurse = 0  
 BEGIN  
   
 /*************************************************************************  
  Create a duplicate ST Loop if there are more than 10,000 INS Segments  
 *************************************************************************/  
 SELECT @intINSCount = Count(RecordID)  
 FROM DataIO834INS  
 WHERE mapJobID  = @intJobID  
  AND IncludeInFile = 1  
  
 IF @intINSCount > @MAXINS  
  BEGIN  
   -- Create a Temp table, and put all the INS records into it  
   SET @varLogMsg = 'Temp table for > 10,000 INS records'  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
     
   CREATE TABLE #tmpINS  
   (  
    RecordID   numeric(18,0) IDENTITY (1,1) NOT NULL ,  
    INSRecordID  numeric(18,0),  
    SubscriberID int,  
    IsSubscriber tinyint  
   )   
  
   INSERT INTO #tmpINS  
   (  
    INSRecordID,   
    SubscriberID,   
    IsSubscriber  
   )  
   (  
    SELECT RecordID,   
      SubscriberID,   
      IsSubscriber  
    FROM DataIO834INS  
    WHERE mapJobID   = @intJobID  
     AND IncludeInFile  = 1  
   )  
     
   IF @@ERROR != 0   
    BEGIN  
     SET @intError = 1  
     GOTO ERRORHANDLER  
    END  
  
   /**********************************  
    Delete the top 10,000 Records  
   **********************************/  
   -- Create a temp table of the same records  
   SELECT *  
   INTO  #tmpINS1  
   FROM #tmpINS  
  
   -- Delete the top 10,000 records  
   SET @varLogMsg = 'Delete the top 10,000 INS records from #tmpINS'  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
     
   DELETE  T1  
   FROM #tmpINS AS T1  
   INNER JOIN (SELECT TOP 10000 *  
      FROM #tmpINS1  
      ORDER BY SubscriberID, IsSubscriber DESC  
      ) AS T2  
    ON T2.[INSRecordID] = T1.[INSRecordID]  
     
   IF @@ERROR != 0   
    BEGIN  
     SET @intError = 1  
     GOTO ERRORHANDLER  
    END  
      
   -- Drop the Temp table we created  
   DROP TABLE #tmpINS1  
  
   -- While Count > 10000  
   WHILE (@intINSCount > @MAXINS)  
    BEGIN  
     -- Create a duplicate ST Loop  
     EXEC @numStRecordID = sp_834_DataIO_InsertDuplicateSTLoop @intJobID  
  
     -- Point the INS records in the Temp table to the new INS RecordID  
     SET @varLogMsg = 'Point the INS records in the Temp table to the new INS RecordID'  
     EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
       
     UPDATE DOINS  
     SET  StRecordID  = @numStRecordID,  
       ParentRecordID  = @numStRecordID  
     FROM DataIO834INS DOINS  
     INNER JOIN #tmpINS T  
      ON DOINS.RecordID = T.INSRecordID  
     WHERE DOINS.mapJobID = @intJobID  
       
     IF @@ERROR != 0   
      BEGIN  
       SET @intError = 1  
       GOTO ERRORHANDLER  
      END  
      
     /*********************************  
      Delete the top 10,000 Records  
     *********************************/  
     -- Create a temp table of the same records  
     SELECT *  
     INTO  #tmpINS2  
     FROM #tmpINS  
  
     -- Delete the top 10,000 records  
     SET @varLogMsg = 'Delete the next top 10,000 INS records from #tmpINS'  
     EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
       
     DELETE  T1  
     FROM #tmpINS AS T1  
     INNER JOIN (SELECT TOP 10000 *  
        FROM #tmpINS2  
        ORDER BY SubscriberID, IsSubscriber DESC  
        ) AS T2  
      ON T2.[INSRecordID] = T1.[INSRecordID]  
       
     IF @@ERROR != 0   
      BEGIN  
       SET @intError = 1  
       GOTO ERRORHANDLER  
      END  
      
     -- Drop the Temp table we created  
     DROP TABLE #tmpINS2  
  
     -- Get a count of the  records in the Temp Table  
     SELECT @intINSCount = Count(RecordID)  
     FROM #tmpINS  
       
     -- Insert duplicate BGN, N1, etc., for any cloned ST loops that were just created  
     DECLARE @minStID int  
       
     SELECT @minStID = MIN(RecordID)   
     FROM DataIO834ST  
     WHERE mapJobID = @intJobID  
  
     EXEC sp_834_DataIO_InsertDuplicateBGN     @intJobID   = @intJobID,   
                  @intSourceStID  = @minStID,   
                  @intCopyStID  = @numStRecordID  
                  
     EXEC sp_834_DataIO_InsertDuplicateTrxPolicyNum  @intJobID   = @intJobID,   
                  @intSourceStID  = @minStID,   
                  @intCopyStID  = @numStRecordID  
                  
     EXEC sp_834_DataIO_InsertDuplicateFileEffDate   @intJobID   = @intJobID,   
                  @intSourceStID = @minStID,   
                  @intCopyStID  = @numStRecordID  
            
     EXEC sp_834_DataIO_InsertDuplicateN1Segments   @intJobID   = @intJobID,   
                  @intSourceStID  = @minStID,   
                  @intCopyStID  = @numStRecordID  
    END  
 
   -- Drop the temp Table  
   DROP TABLE #tmpINS  
  
   -- Update the ST IDs  
   EXEC sp_834_DataIO_Update_Linked_RecordID @intClientID  = @intClientID,   
              @intJobID   = @intJobID,  
              @intStartingLoop = @intStartingLoop,  
              @intReCurse   = 1,  
              @intPrintSQLOnly = @intPrintSQLOnly  
          
    
   /* Move any whole families "separated" by the ST "split" to the last ST group created.  
      (By HIPAA standards, a dependent cannot appear in a trx set without his subscriber.) */  
   -- First, only update the INS records (the rest will get fixed below)  
   DECLARE @maxStID int     
   SELECT @maxStID = MAX(RecordID)  
   FROM DataIO834ST  
   WHERE mapJobID = @intJobID  
  
   SET @varLogMsg = 'Update families spanning more than one ST loop'  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
     
   UPDATE INS  
   SET  ParentRecordID = @maxStID,  
		StRecordID  = @maxStID  
   FROM DataIO834INS INS  
   WHERE INS.SubscriberID IN ( -- This subquery finds "families" spanning more than one ST loop.  
            SELECT SubscriberID  
            FROM DataIO834ins  
            WHERE mapJobID  = @intJobID  
             --AND IncludeInFile = 1  
            GROUP BY SubscriberID  
            HAVING Count(DISTINCT STRecordID) > 1  
            )  
    AND INS.mapJobID  = @intJobID  
    --AND INS.IncludeInFile = 1  
  
   IF @@ERROR != 0   
    BEGIN  
     SET @intError = 1  
     GOTO ERRORHANDLER  
    END  
      
   -- Second, update the STRecordID for all segments below INS:  
   -- This will also correct any incorrect STRecordIDs from the recursed call.  
   SET @varLogMsg = 'Temp Table: List of tables that are not any headers, trailers, or the INS segment'  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
     
   DECLARE @TableName varchar(255),  
     @sql1  varchar(8000)  
     
   DECLARE @recordCountTableName int,@recordPositionTableName int  
   CREATE TABLE #tmpTableName(recordPositionTableName int identity(1,1), TableName varchar(255))  
  
   INSERT INTO #tmpTableName(TableName)  
   --DECLARE csr CURSOR FAST_FORWARD FOR    
    SELECT DISTINCT T.TableName  
    FROM    mapJobsSegment JS     
    INNER JOIN mapSegment S    
       ON JS.mapSegmentID  = S.mapSegmentID    
    INNER JOIN mapTables T    
       ON S.mapTablesID  = T.mapTablesID    
    WHERE mapJobsID   = @intJobID    
     AND JS.ActiveSegment = 1    
     AND S.mapSegmentID  NOT IN (209,262,264,201,202,203,204,205,206,207,208,261,265,263)  -- not any of the "headers, "trailers", or the INS segment.  
                                
   --OPEN csr  
   --FETCH NEXT FROM csr INTO @tablename  
     
   --WHILE @@fetch_status=0  
   SELECT @recordCountTableName = count(*), @recordPositionTableName = 1 FROM #tmpTableName  
  
   WHILE (@recordPositionTableName <= @recordCountTableName)  
    BEGIN  
     SELECT @TableName = TableName   
     FROM #tmpTableName  
     WHERE recordPositionTableName = @recordPositionTableName  
       
     SET @varLogMsg = 'Update the STRecordID for all segments below INS'  
     EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
       
     SET @sql1 = ' UPDATE  DO  
         SET  StRecordID   = INS.StRecordID  
         FROM  DataIO834INS INS  
         JOIN  '+ @TableName + ' DO  
          ON INS.mapJobID  = DO.mapJobID  
          AND INS.MemberID  = DO.MemberID  
         WHERE  INS.mapJobID  = ' + cast(@intJobID as varchar) + '   
          AND INS.StRecordID  != DO.StRecordID  
          AND DO.IncludeInFile = 1'  
     EXEC (@sql1)  
       
     IF @@ERROR != 0   
      BEGIN  
       SET @intError = 1  
       GOTO ERRORHANDLER  
      END  
       
     --FETCH NEXT FROM csr INTO  @tablename  
     SET @recordPositionTableName = @recordPositionTableName + 1  
    END  
   --CLOSE csr  
   --DEALLOCATE csr  
   DROP TABLE #tmpTableName  
     
   IF @@ERROR != 0   
    BEGIN  
     SET @intError = 1  
     GOTO ERRORHANDLER  
    END  
  
   -- Update the GE segment to reflect the correct number of ST loops.  
   SET @varLogMsg = 'Update the GE segment to reflect the correct number of ST loops'  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
     
   DECLARE @intSTCount int   
      
   SELECT @intSTCount  = COUNT(*)    
   FROM DataIO834ST    
   WHERE mapJobID  = @intJobID    
    AND IncludeInFile = 1    
     
   UPDATE  DataIO834GE  
   SET  GE01_Number_Of_TS_Included = @intSTCount  
   WHERE mapJobID  = @intJobID  
    AND IncludeInFile = 1  
     
   IF @@ERROR != 0   
    BEGIN  
     SET @intError = 1  
     GOTO ERRORHANDLER  
    END  
  END  
   
 END   
  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END


/*** Error out duplicate member-level records that were created for track changes / archiving ***/  
SET @varLogMsg = 'Error out duplicate member-level records'  
  
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834INS', 0   
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834NM1', 0   
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834PER', 0   
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834N3', 0   
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834N4', 0   
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834DMG', 0   
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834ICM', 0   
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834LUI', 0   
  
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834DTP', 0   
EXEC sp_TrackChanges_834_DataIO_RemoveDuplicateRecord @intClientID, @intJobID, @intJobRunLogID, 'DataIO834REF', 0   
  
  
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1  
      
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
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go

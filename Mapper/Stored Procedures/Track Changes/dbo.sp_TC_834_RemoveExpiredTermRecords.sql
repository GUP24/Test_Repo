CREATE PROCEDURE stage.sp_TC_834_RemoveExpiredTermRecords 
      ( 
      @intEmployersID as int, 
      @intJobsID as int 
      ) 
 
 
AS 
 
 
/****************************************************************** 
Purpose : Reads registry key 'DaysToSendTerms' and acts accordingly: 
  1)  If key = '1', then removes term records if they were sent in the 
      previous file. 
  2)  If key greater than '1', then removes records whose term dates 
      are older than the number of days specified by the key. 
      (i.e., if key=31, remove all records with term dates older than 31 days.) 
 
Inputs  :    EmployersID, JobID 
 
Returns :    None 
 
 
History: 
  Nathan Johnson  6/14/2004 Created 
 
  Richard W Collins 07/30/2004 Modified 
 
  Added code to look for Positive file only. 
  This will set the Include in File flag to 89 
  when the SendNoTerms job registry key is set 
  to 1. 
 
  Richard W Collins 08/24/2004 Modified 
 
  Added new job registry key SendTermsOnce 
  This code will include terms only once on the file when the key = 1 
  This was added due to the DaysToSendTerms job registry key 
  not working for future effective terminations when DaysToSendTerms = 1 
 
  Richard W Collins 08/27/2004 Modified 
 
  For the DaysToSendTerms and SendTermsOnce job registry logic, added 
  condition that the term date from the archive matches the current term date 
  before dropping the term.  This will allow changes in a term date to be 
  shown between job runs. 
 
  Nathan Johnson  09/17/2004 Modified 
  Added code to set DTP.IncludeInFile to 88 where the "Parent" HD.IncludeInFile=88, 
  in case not all HD loops are termed, so that the SE Count will be correct. 
 
  Richard Collins  10/08/2004 Modified 
  Added new functionality for SendNoTermsPast key which will send no terms older than 
  the date passed in using this job registry key. 
 
  Richard Collins	05/10/2005 Modified
  Added tighter join between HD and DTP tables to join on ProductBAFFCode
  to prevent interfaces with multiple products mismatching and not showing rehires
  TD #3875
 
  Richard Collins	03/09/2007 Modified - TD #2197 (BAEDI) and ITG #49850
  Added registry key functionality for "SendNoFutureTerms"
  When SendNoFutureTerms = 1 then any terminations greater than today's date 
  will be surpressed
 
  Gopala			03/09/2007 Modified - TD #2200 (BAEDI) and ITG #49850
  Added registry key functionality for "SendNoFutureTermsPast"
  When SendNoFutureTerms >=1 then any terminations which are xx days less
  than Coverage End date (future date) will be suppressed.
 
  Bobby Viall		04/18/2007 Modified - TD #2176 (BAEDI) and ITG #52315
  Added functionality to existing "SendTermsOnce" key.
  This new logic will check the 337 Employment End Date in conjunction with the existing 349 and 357 date logic.
 
 
*******************************************************************/ 
 
SET NOCOUNT ON 
 
DECLARE @intError  int 
DECLARE @varMessage  varchar(255) 
DECLARE @varSPName  varchar(50) 
 
 
/*----------------------------------------- 
declare @intEmployersID int, 
 @intJobsID int 
select @intEmployersID = 50, 
 @intJobsID = 471 
-----------------------------------------*/ 
 
 
/* 
 Richard W Collins 10/08/2004 
 SendNoTermsPast Job Registry Code 
 Code will send terms that are the same as or newer than the date passed in 
 this job registry key. 
 
 example: 
 SendNoTermsPast = 1/1/2004  - Sends terms dated 1/1/2004 or more recent 
 SendNoTermsPast = NULL - no logic applied 
 
*/ 
 
 
 
DECLARE @SendNoTermsPast varchar(60) 
EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'SendNoTermsPast', 
    @SendNoTermsPast OUTPUT 
 
SET @SendNoTermsPast = IsNull(@SendNoTermsPast, '') 
 
 
IF IsDate(@SendNoTermsPast) = 1 
BEGIN 
 
 -- Mark HD for any records that have DTP*349 older than check-date. 
 
 UPDATE HD 
 SET IncludeInFile = 89 
 FROM DataOut834HD HD 
 JOIN DataOut834DTP DTP 
  ON dbo.ParentDMTableID(DTP.mapDMTableID, default) = HD.mapDMTableID 
  AND HD.MapperID = DTP.MapperID 
  AND HD.mapJobsID = DTP.mapJobsID 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 JOIN  ArchiveDataOut834DTP ArcDTP 
  on HD.MapperID = ArcDTP.MapperID 
  and HD.mapJobsID = ArcDTP.mapJobsID 
  and DTP.mapDMTableID = ArcDTP.mapDMTableID 
 WHERE HD.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND ArcDTP.DTP03_Date_Time_Period is not null  -- no matter how old the term date is, we want to send AT LEAST ONCE. 
 AND DTP.DTP03_Date_Time_Period = ArcDTP.DTP03_Date_Time_Period -- show changed term records 
 AND cast(DTP.DTP03_Date_Time_Period as datetime) < cast(@SendNoTermsPast as datetime)  -- regkey date. 
 -- TD #2197 - make sure the last time this term was actually sent 
 -- (Done in support of SendNoFutureTerms where these are marked as 90)
 AND ISNULL(ArcDTP.IncludeInFile,0) != 90
 
 -- Send change to entire loop 2300 Loop 
 UPDATE  DTP 
 SET IncludeInFile = 89 
 FROM  dataout834HD HD 
 JOIN  DataOut834DTP DTP  ON  HD.mapJobsID = DTP.mapJobsID 
     AND HD.MapperID = DTP.MapperID 
     AND HD.mapDMTableID = dbo.ParentDMTableID(DTP.mapDMTableID, default)
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  	AND HD.ProductBAFFCode = DTP.ProductBAFFCode 
 WHERE  HD.mapJobsID = @intJobsID 
 AND  HD.IncludeInFile = 89 
 AND DTP.IncludeInFile = 1 
 
 
 -- Mark INS for any records who have *ALL* HD segments turned off (i.e., no current coverage). 
 -- (Note: If only some HD segments are not being sent because they are past the check-date, 
 --        but one or more HD segments is still "good", we don't want to remove the entire 
 --   transaction, so this logic shouldn't apply.) 
 
 UPDATE INS 
 SET IncludeInFile = 89 
 FROM DataOut834INS INS 
 WHERE INS.mapJobsID = @intJobsID 
 AND INS.MapperID IN 
  ( 
  select Distinct MapperID 
  from DataOut834HD 
  where mapJobsID = @intJobsID 
  and MapperID in    ------ Any HD segment is 89 ------------------------ 
   ( 
   select distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeInFile = 89 
   ) 
  and MapperID not in  ------ One or more HD segments is NOT 89 ----------- 
   ( 
   select Distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeinFile <> 89 
   ) 
  ) 
 
 
 -- Mark INS for records that have a DTP*357 Date older than the check-date. 
 -- (Note: DTP*357 in Loop 2000 is "Eligibility End Date", and is understood by 
 --        the carrier to mean that we want to terminate ALL coverage for this 
 --        member.  If this date exists and is older than the check date, remove 
 --        the entire transaction from the file.) 
 
 UPDATE  INS 
 SET IncludeInFile = 89 
 FROM DataOut834INS INS 
 JOIN DataOut834DTP DTP 
  ON INS.mapJobsID = DTP.mapJobsID 
  AND INS.MapperID = DTP.MapperID 
 JOIN  ArchiveDataOut834DTP ArcDTP 
  ON INS.MapperID = ArcDTP.MapperID 
  AND INS.mapJobsID = ArcDTP.mapJobsID 
  AND DTP.mapDMTableID = ArcDTP.mapDMTableID 
  --and DTP.DTP01_Date_Time_Qualifier = ArcDTP.DTP01_Date_Time_Qualifier 
 WHERE INS.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '357' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND ArcDTP.DTP03_Date_Time_Period is not null -- no matter how old the term date is, we want to send AT LEAST ONCE. 
 AND DTP.DTP03_Date_Time_Period = ArcDTP.DTP03_Date_Time_Period -- show changed term records 
 AND cast(DTP.DTP03_Date_Time_Period as datetime) < cast(@SendNoTermsPast as datetime)  -- regkey date. 
 -- TD #2197 - make sure the last time this term was actually sent 
 -- (Done in support of SendNoFutureTerms where these are marked as 90)
 AND ISNULL(ArcDTP.IncludeInFile,0) != 90 
 
 
 -- Remove entire Transaction from the file where INS.IncludeInFile = 88.... 
 EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, 
      @intJobsID, 
      'DataOut834INS', 
      89 
 
 
END 
 
 
 
/* End SendNoTermsPast Code   */ 
 
 
 
/* 
 Richard W Collins 08/24/2004 
 SendTermsOnce Job Registry Code 
 Code will send terms once when 
 SendTermsOnce = 1 
 
*/ 
 
 
DECLARE @SendTermsOnce INT 
EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'SendTermsOnce', 
    @SendTermsOnce OUTPUT 
 
SET @SendTermsOnce = IsNull(@SendTermsOnce, 0) 
 
 
IF @SendTermsOnce = 1 
BEGIN 
 
 -- Mark HD for any records that have DTP*349 older than check-date. 
 
 UPDATE HD 
 SET IncludeInFile = 88 
 FROM DataOut834HD HD 
 JOIN DataOut834DTP DTP 
  ON dbo.ParentDMTableID(DTP.mapDMTableID, default) = HD.mapDMTableID 
  AND HD.MapperID = DTP.MapperID 
  AND HD.mapJobsID = DTP.mapJobsID 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 JOIN  ArchiveDataOut834DTP ArcDTP 
  on HD.MapperID = ArcDTP.MapperID 
  and HD.mapJobsID = ArcDTP.mapJobsID 
  and DTP.mapDMTableID = ArcDTP.mapDMTableID 
 WHERE HD.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND ArcDTP.DTP03_Date_Time_Period is not null  -- no matter how old the term date is, we want to send AT LEAST ONCE. 
 -- Added on 8/27/2004 by RWC 
 AND DTP.DTP03_Date_Time_Period = ArcDTP.DTP03_Date_Time_Period -- show changed term records 
 -- TD #2197 - make sure the last time this term was actually sent 
 -- (Done in support of SendNoFutureTerms where these are marked as 90)
 AND ISNULL(ArcDTP.IncludeInFile,0) != 90
 
 -- Send change to entire loop 2300 Loop 
 UPDATE  DTP 
 SET IncludeInFile = 88 
 FROM  dataout834HD HD 
 JOIN  DataOut834DTP DTP  ON  HD.mapJobsID = DTP.mapJobsID 
     AND HD.MapperID = DTP.MapperID 
     AND HD.mapDMTableID = dbo.ParentDMTableID(DTP.mapDMTableID, default) 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
 	 AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 WHERE  HD.mapJobsID = @intJobsID 
 AND  HD.IncludeInFile = 88 
 AND DTP.IncludeInFile = 1 
 
 
 -- Mark INS for any records who have *ALL* HD segments turned off (i.e., no current coverage). 
 -- (Note: If only some HD segments are not being sent because they are past the check-date, 
 --        but one or more HD segments is still "good", we don't want to remove the entire 
 --   transaction, so this logic shouldn't apply.) 
 
 UPDATE INS 
 SET IncludeInFile = 88 
 FROM DataOut834INS INS 
 WHERE INS.mapJobsID = @intJobsID 
 AND INS.MapperID IN 
  ( 
  select Distinct MapperID 
  from DataOut834HD 
  where mapJobsID = @intJobsID 
  and MapperID in    ------ Any HD segment is 88 ------------------------ 
   ( 
   select distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeInFile = 88 
   ) 
  and MapperID not in  ------ One or more HD segments is NOT 88 ----------- 
   ( 
   select Distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeinFile <> 88 
   ) 
  ) 
 
 
 -- Mark INS for records that have a DTP*357 Date older than the check-date. 
 -- (Note: DTP*357 in Loop 2000 is "Eligibility End Date", and is understood by 
 --        the carrier to mean that we want to terminate ALL coverage for this 
 --        member.  If this date exists and is older than the check date, remove 
 --        the entire transaction from the file.) 
 
 UPDATE  INS 
 SET IncludeInFile = 88 
 FROM DataOut834INS INS 
 JOIN DataOut834DTP DTP 
  ON INS.mapJobsID = DTP.mapJobsID 
  AND INS.MapperID = DTP.MapperID 
 JOIN  ArchiveDataOut834DTP ArcDTP 
  ON INS.MapperID = ArcDTP.MapperID 
  AND INS.mapJobsID = ArcDTP.mapJobsID 
  AND DTP.mapDMTableID = ArcDTP.mapDMTableID 
  --and DTP.DTP01_Date_Time_Qualifier = ArcDTP.DTP01_Date_Time_Qualifier 
 WHERE INS.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '357' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND ArcDTP.DTP03_Date_Time_Period is not null -- no matter how old the term date is, we want to send AT LEAST ONCE. 
 -- Added on 8/27/2004 by RWC 
 AND DTP.DTP03_Date_Time_Period = ArcDTP.DTP03_Date_Time_Period -- show changed term records 
 -- TD #2197 - make sure the last time this term was actually sent 
 -- (Done in support of SendNoFutureTerms where these are marked as 90)
 AND ISNULL(ArcDTP.IncludeInFile,0) != 90
 
 
 -- TD #2176 (BAEDI) - Mark INS for records that have a DTP*337 Date older than the check-date. 
 -- (Note: DTP*337 in Loop 2000 is "Employment End Date", and is understood by 
 --        the carrier to mean that we want to terminate ALL coverage for this 
 --        member.  If this date exists and is older than the check date, remove 
 --        the entire transaction from the file.) 
 
 UPDATE  INS 
 SET IncludeInFile = 88 
 FROM DataOut834INS INS 
 	JOIN DataOut834DTP DTP 
 		ON INS.mapJobsID = DTP.mapJobsID 
 		AND INS.MapperID = DTP.MapperID 
 	JOIN  ArchiveDataOut834DTP ArcDTP 
 		ON INS.MapperID = ArcDTP.MapperID 
 		AND INS.mapJobsID = ArcDTP.mapJobsID 
 		AND DTP.mapDMTableID = ArcDTP.mapDMTableID 
 		--and DTP.DTP01_Date_Time_Qualifier = ArcDTP.DTP01_Date_Time_Qualifier 
 WHERE INS.mapjobsid = @intJobsID 
 	AND DTP.DTP01_Date_Time_Qualifier = '337' 
 	AND DTP.DTP03_Date_Time_Period is not null 
 	AND ArcDTP.DTP03_Date_Time_Period is not null -- no matter how old the term date is, we want to send AT LEAST ONCE. 
 	-- Added on 8/27/2004 by RWC 
 	AND DTP.DTP03_Date_Time_Period = ArcDTP.DTP03_Date_Time_Period -- show changed term records 
 	-- TD #2197 - make sure the last time this term was actually sent 
 	-- (Done in support of SendNoFutureTerms where these are marked as 90)
 	AND ISNULL(ArcDTP.IncludeInFile,0) != 90
 
 
 -- Remove entire Transaction from the file where INS.IncludeInFile = 88.... 
 EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, 
      @intJobsID, 
      'DataOut834INS', 
      88 
END 
 
 
/* End SendTermsOnce Code   */ 
 
 
 
 
-- Get the RegKey Value........... 
DECLARE @DaysToSendTerms INT 
EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'DaysToSendTerms', 
    @DaysToSendTerms OUTPUT 
 
SET @DaysToSendTerms = IsNull(@DaysToSendTerms, 0) 
 
IF @DaysToSendTerms >= 1 
BEGIN 
 
 -- Mark HD for any records that have DTP*349 older than check-date. 
 
 UPDATE HD 
 SET IncludeInFile = 88 
 FROM DataOut834HD HD 
 JOIN DataOut834DTP DTP 
  ON dbo.ParentDMTableID(DTP.mapDMTableID, default) = HD.mapDMTableID 
  AND HD.MapperID = DTP.MapperID 
  AND HD.mapJobsID = DTP.mapJobsID 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 JOIN  ArchiveDataOut834DTP ArcDTP 
  on HD.MapperID = ArcDTP.MapperID 
  and HD.mapJobsID = ArcDTP.mapJobsID 
  and DTP.mapDMTableID = ArcDTP.mapDMTableID 
 WHERE HD.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND ArcDTP.DTP03_Date_Time_Period is not null  -- no matter how old the term date is, we want to send AT LEAST ONCE. 
 AND DATEDIFF(dd, DTP.DTP03_Date_Time_Period, GETDATE()) > @DaysToSendTerms  -- regkey days. 
 -- Added on 8/27/2004 by RWC 
 AND DTP.DTP03_Date_Time_Period = ArcDTP.DTP03_Date_Time_Period -- show changed term records 
 -- TD #2197 - make sure the last time this term was actually sent 
 -- (Done in support of SendNoFutureTerms where these are marked as 90)
 AND ISNULL(ArcDTP.IncludeInFile,0) != 90 
 
 -- Send change to entire loop 2300 Loop 
 UPDATE  DTP 
 SET IncludeInFile = 88 
 FROM  Dataout834HD HD 
 JOIN  DataOut834DTP DTP  ON  HD.mapJobsID = DTP.mapJobsID 
     AND HD.MapperID = DTP.MapperID 
     AND HD.mapDMTableID = dbo.ParentDMTableID(DTP.mapDMTableID, default) 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  	 AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 WHERE  HD.mapJobsID = @intJobsID 
 AND  HD.IncludeInFile = 88 
 AND DTP.IncludeInFile = 1 
 
 -- Mark INS for any records who have *ALL* HD segments turned off (i.e., no current coverage). 
 -- (Note: If only some HD segments are not being sent because they are past the check-date, 
 --        but one or more HD segments is still "good", we don't want to remove the entire 
 --   transaction, so this logic shouldn't apply.) 
 
 UPDATE INS 
 SET IncludeInFile = 88 
 FROM DataOut834INS INS 
 WHERE INS.mapJobsID = @intJobsID 
 AND INS.MapperID IN 
  ( 
  select Distinct MapperID 
  from DataOut834HD 
  where mapJobsID = @intJobsID 
  and MapperID in    ------ Any HD segment is 88 ------------------------ 
   ( 
   select distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeInFile = 88 
   ) 
  and MapperID not in  ------ One or more HD segments is NOT 88 ----------- 
   ( 
   select Distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeinFile <> 88 
   ) 
  ) 
 
 
 -- Mark INS for records that have a DTP*357 Date older than the check-date. 
 -- (Note: DTP*357 in Loop 2000 is "Eligibility End Date", and is understood by 
 --        the carrier to mean that we want to terminate ALL coverage for this 
 --        member.  If this date exists and is older than the check date, remove 
 --        the entire transaction from the file.) 
 
 UPDATE  INS 
 SET IncludeInFile = 88 
 FROM DataOut834INS INS 
 JOIN DataOut834DTP DTP 
  ON INS.mapJobsID = DTP.mapJobsID 
  AND INS.MapperID = DTP.MapperID 
 JOIN  ArchiveDataOut834DTP ArcDTP 
  ON INS.MapperID = ArcDTP.MapperID 
  AND INS.mapJobsID = ArcDTP.mapJobsID 
  AND DTP.mapDMTableID = ArcDTP.mapDMTableID 
  --and DTP.DTP01_Date_Time_Qualifier = ArcDTP.DTP01_Date_Time_Qualifier 
 

 WHERE INS.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '357' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND ArcDTP.DTP03_Date_Time_Period is not null -- no matter how old the term date is, we want to send AT LEAST ONCE. 
 AND DATEDIFF(dd, DTP.DTP03_Date_Time_Period, GETDATE()) > @DaysToSendTerms 
 -- Added on 8/27/2004 by RWC 
 AND DTP.DTP03_Date_Time_Period = ArcDTP.DTP03_Date_Time_Period -- show changed term records 
 -- TD #2197 - make sure the last time this term was actually sent 
 -- (Done in support of SendNoFutureTerms where these are marked as 90)
 AND ISNULL(ArcDTP.IncludeInFile,0) != 90 
 
 
 -- Remove entire Transaction from the file where INS.IncludeInFile = 88.... 
 EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, 
      @intJobsID, 
      'DataOut834INS', 
      88 
END 
 
-- Richard Collins - 7/30/04 
-- Retrieve SendNoTerms RegKey Value if it exists 
 
DECLARE @SendNoTerms int 
EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'SendNoTerms', 
    @SendNoTerms OUTPUT 
 
IF ISNULL(@SendNoTerms, 0) = 1 
BEGIN 
 
 
 -- Mark all HD loops with DTP*349 Term Dates. 
 UPDATE HD 
 SET IncludeInFile = 89 
 FROM DataOut834HD HD 
 JOIN DataOut834DTP DTP 
  ON dbo.ParentDMTableID(DTP.mapDMTableID, default) = HD.mapDMTableID 
  AND HD.MapperID = DTP.MapperID 
  AND HD.mapJobsID = DTP.mapJobsID 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 WHERE HD.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND DTP.DTP03_Date_Time_Period is not null 
 
 -- Send change to entire loop 2300 Loop 
 UPDATE  DTP 
 SET IncludeInFile = 89 
 FROM  Dataout834HD HD 
 JOIN  DataOut834DTP DTP  ON  HD.mapJobsID = DTP.mapJobsID 
    AND HD.MapperID = DTP.MapperID 
    AND HD.mapDMTableID = dbo.ParentDMTableID(DTP.mapDMTableID, default) 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  	AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 WHERE  HD.mapJobsID = @intJobsID 
 AND  HD.IncludeInFile = 89 
 AND DTP.IncludeInFile = 1 
 
 -- Mark all INS records that don't contain any active HD loops. 
 UPDATE INS 
 SET IncludeInFile = 89 
 FROM DataOut834INS INS 
 WHERE INS.mapJobsID = @intJobsID 
 AND INS.MapperID IN 
  ( 
  select Distinct MapperID 
  from DataOut834HD 
  where mapJobsID = @intJobsID 
  and MapperID in    ------ Any HD segment is 89 ------------------------ 
   ( 
   select distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeInFile = 89 
   ) 
  and MapperID not in  ------ One or more HD segments is NOT 89 ----------- 
   ( 
   select Distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeinFile <> 89 
   ) 
  ) 
 
 -- Mark INS records that have a DTP*357 date (Elig. End Date). 
 UPDATE  INS 
 SET IncludeInFile = 89 
 FROM DataOut834INS INS 
 JOIN DataOut834DTP DTP 
  ON  INS.mapJobsID = DTP.mapJobsID 
  AND  INS.MapperID = DTP.MapperID 
 WHERE INS.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '357' 
 AND DTP.DTP03_Date_Time_Period is not null 
 
 -- Propagate flag to all segments. 
 EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, 
      @intJobsID, 
      'DataOut834INS', 
      89 
 
 
END 





/**********************************************

	Send No Future Terms

***********************************************/



DECLARE @SendNoFutureTerms int 
EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'SendNoFutureTerms', 
    @SendNoFutureTerms OUTPUT 
 
IF ISNULL(@SendNoFutureTerms, 0) = 1 
BEGIN 
 
 
 -- Mark all HD loops with DTP*349 Term Dates. 
 UPDATE HD 
 SET IncludeInFile = 90 
 FROM DataOut834HD HD 
 JOIN DataOut834DTP DTP 
  ON dbo.ParentDMTableID(DTP.mapDMTableID, default) = HD.mapDMTableID 
  AND HD.MapperID = DTP.MapperID 
  AND HD.mapJobsID = DTP.mapJobsID 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 WHERE HD.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND cast(DTP.DTP03_Date_Time_Period as datetime) > GETDATE()  -- Future dated terms
 
 -- Send change to entire loop 2300 Loop 
 UPDATE  DTP 
 SET IncludeInFile = 90 
 FROM  Dataout834HD HD 
 JOIN  DataOut834DTP DTP  ON  HD.mapJobsID = DTP.mapJobsID 
    AND HD.MapperID = DTP.MapperID 
    AND HD.mapDMTableID = dbo.ParentDMTableID(DTP.mapDMTableID, default) 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  	AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 WHERE  HD.mapJobsID = @intJobsID 
 AND  HD.IncludeInFile = 90 
 AND DTP.IncludeInFile = 1 
 
 -- Mark all INS records that don't contain any active HD loops. 
 UPDATE INS 
 SET IncludeInFile = 90 
 FROM DataOut834INS INS 
 WHERE INS.mapJobsID = @intJobsID 
 AND INS.MapperID IN 
  ( 
  select Distinct MapperID 
  from DataOut834HD 
  where mapJobsID = @intJobsID 
  and MapperID in    ------ Any HD segment is 90 ------------------------ 
   ( 
   select distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeInFile = 90 
   ) 
  and MapperID not in  ------ One or more HD segments is NOT 90 ----------- 
   ( 
   select Distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeinFile <> 90 
   ) 
  ) 
 
 -- Mark INS records that have a DTP*357 date (Elig. End Date). 
 UPDATE  INS 
 SET IncludeInFile = 90 
 FROM DataOut834INS INS 
 JOIN DataOut834DTP DTP 
  ON  INS.mapJobsID = DTP.mapJobsID 
  AND  INS.MapperID = DTP.MapperID 
 WHERE INS.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '357' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND cast(DTP.DTP03_Date_Time_Period as datetime) > GETDATE()  -- Future dated terms 
 
 -- Propagate flag to all segments. 
 EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, 
      @intJobsID, 
      'DataOut834INS', 
      90 
 
 
END 


/**********************************************

	Send No Future Terms past xx days   (TD #2200)

***********************************************/


DECLARE @SendNoFutureTermsPast int 
EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'SendNoFutureTermsPast', 
    @SendNoFutureTermsPast OUTPUT 
 
IF ISNULL(@SendNoFutureTermsPast, 0) >= 1 
BEGIN 
 
 
 -- Mark all HD loops with DTP*349 Term Dates. 
 UPDATE HD 
 SET IncludeInFile = 92 
 FROM DataOut834HD HD 
 JOIN DataOut834DTP DTP 
  ON dbo.ParentDMTableID(DTP.mapDMTableID, default) = HD.mapDMTableID 
  AND HD.MapperID = DTP.MapperID 
  AND HD.mapJobsID = DTP.mapJobsID 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 WHERE HD.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '349' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND DATEDIFF(dd, GETDATE(), cast(DTP.DTP03_Date_Time_Period as datetime)) > @SendNoFutureTermsPast 

 
 -- Send change to entire loop 2300 Loop 
 UPDATE  DTP 
 SET IncludeInFile = 92 
 FROM  Dataout834HD HD 
 JOIN  DataOut834DTP DTP  ON  HD.mapJobsID = DTP.mapJobsID 
    AND HD.MapperID = DTP.MapperID 
    AND HD.mapDMTableID = dbo.ParentDMTableID(DTP.mapDMTableID, default) 
  -- Added to make sure we join on the same products if multiple products are pulled 
  -- NISD C14 has Product 1 and 72.
  	AND HD.ProductBAFFCode = DTP.ProductBAFFCode
 WHERE  HD.mapJobsID = @intJobsID 
 AND  HD.IncludeInFile = 92 
 AND DTP.IncludeInFile = 1 
 
 -- Mark all INS records that don't contain any active HD loops. 
 UPDATE INS 
 SET IncludeInFile = 92 
 FROM DataOut834INS INS 
 WHERE INS.mapJobsID = @intJobsID 
 AND INS.MapperID IN 
  ( 
  select Distinct MapperID 
  from DataOut834HD 
  where mapJobsID = @intJobsID 
  and MapperID in    ------ Any HD segment is 92 ------------------------ 
   ( 
   select distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeInFile = 92
   ) 
  and MapperID not in  ------ One or more HD segments is NOT 92 ----------- 
   ( 
   select Distinct MapperID from DataOut834HD 
   where mapjobsid = @intJobsID and IncludeinFile <> 92 
   ) 
  ) 
 
 -- Mark INS records that have a DTP*357 date (Elig. End Date). 
 UPDATE  INS 
 SET IncludeInFile = 92 
 FROM DataOut834INS INS 
 JOIN DataOut834DTP DTP 
  ON  INS.mapJobsID = DTP.mapJobsID 

  AND  INS.MapperID = DTP.MapperID 
 WHERE INS.mapjobsid = @intJobsID 
 AND DTP.DTP01_Date_Time_Qualifier = '357' 
 AND DTP.DTP03_Date_Time_Period is not null 
 AND cast(DTP.DTP03_Date_Time_Period as datetime) > GETDATE()  -- Future dated terms 
 
 -- Propagate flag to all segments. 
 EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, 
      @intJobsID, 
      'DataOut834INS', 
      92 
 
END 


 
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
   WHEN 1 THEN 'Error There was a Problem Removing Expired Term Records' 
   END 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 

go
dba.stagetodbo
go

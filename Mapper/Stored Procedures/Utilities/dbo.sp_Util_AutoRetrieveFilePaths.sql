CREATE PROCEDURE stage.sp_Util_AutoRetrieveFilePaths  
  
AS        
        
BEGIN        
        
/******************************************************************        
Purpose : This Proc will Query mapAutoLoadConfig table to retrieve JobID, Path and Filenames  
Returns : None              
Authors : Anthony Bowman 08/23/2010             
History: Sean Dwyer  10/03/2012     
   Changed JOIN type from INNER to LEFT    
   Added new field:  CopyFileToLoadLocation   
     
   Y. Roze 13 March 2013  
   Removed clmns TotalFileCount, ThreadRun  
   Added column HasSubfolders   
Sample:   
 exec   sp_Util_AutoRetrieveFilePaths xxx        
*******************************************************************/          
        
create table #Results
(
	mapAutoConfigID int,
	mapClientID int, 
	mapJobsID int,
	FilePath varchar(100),
	FileName varchar(500),
	IsActive int,
	FileDirectory varchar(1500),
	DestFileName varchar(255),
	CopyFileToLoadLocation bit,
	HasSubFolders bit

)

create table #MoreThanOneFileNameRecordPerJob
(
	mapJobsID int,
	FileName varchar(500),
	RecordCount int

)


insert into #Results
SELECT mALC.mapAutoConfigID, mALC.mapClientID, mALC.mapJobsID, mALC.FilePath, mALC.FileName, --mALC.TotalFileCount, mALC.ThreadRun,   
mALC.IsActive, MFLL.FileDirectory, MFLL.FileName, mALC.CopyFileToLoadLocation, mALC.HasSubfolders   
 FROM mapAutoLoadConfig mALC       
 LEFT JOIN mapFileLoadLocations MFLL      
  ON mALC.mapclientID = MFLL.mapEmployersID       
  AND mALC.mapJobsID = MFLL.mapJobsID      
WHERE mALC.IsActive = 1    
        
insert into #MoreThanOneFileNameRecordPerJob
select mapJobsID,
	FileName,
	count(*)
from #Results
group by mapJobsID,
	FileName
having count(*) > 1

delete
from #Results
where exists (select *
			from #MoreThanOneFileNameRecordPerJob
			where #Results.mapJobsID = #MoreThanOneFileNameRecordPerJob.mapJobsID
				and #Results.FileName = #MoreThanOneFileNameRecordPerJob.FileName
				and #Results.FileName != #Results.DestFileName
				and #Results.FileName not like '%;%'
				and #Results.CopyFileToLoadLocation = 1)

select mapAutoConfigID,
	mapClientID, 
	mapJobsID,
	FilePath,
	FileName,
	IsActive,
	FileDirectory,
	DestFileName,
	CopyFileToLoadLocation,
	HasSubFolders
from #Results

END   
  

go
dba.stagetodbo
go

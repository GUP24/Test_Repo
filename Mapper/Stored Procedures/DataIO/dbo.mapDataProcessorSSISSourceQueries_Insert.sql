create procedure stage.mapDataProcessorSSISSourceQueries_Insert @mapJobsID int, 
																@mapFileLoadLogID int,
																@mapTableName varchar(100), 
																@mapSourceQuery varchar(max) as

/* lsh 6/21/16 - QC 205871 - Initial creation */

insert into mapDataProcessorSSISSourceQueries
select @mapJobsID , 
	@mapFileLoadLogID ,
	@mapTableName ,
	@mapSourceQuery


go

dba.stagetodbo

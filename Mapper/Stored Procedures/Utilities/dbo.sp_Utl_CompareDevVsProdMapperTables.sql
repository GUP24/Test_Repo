CREATE PROCEDURE  stage.eeMapper.sp_Utl_CompareDevVsProdMapperTables
			(
			@DevTableName varchar(200), 
			@ProdTableName varchar(200) = 'Default'
			)


AS


/******************************************************************
Purpose :	This Proc will compare the column names and types of
		any Mapper table to any Campus table on the same server.

Inputs  :   	@MapperTableName
		@CampusTableName
		
Returns :   	Table/Result set

Authors	:	Nathan Johnson 		03/25/2004

History:	


Sample: exec sp_Utl_CompareDevVsProdMapperTables 'Persons50', 'Persons50'

*******************************************************************/

if isnull(@ProdTableName, 'Default') = 'Default'
set @ProdTableName = @DevTableName

select  'colname'=d_sc.name, d_sc.colorder,
	'coltype' = case when d_sc.xtype in (175, 239, 99, 231, 35, 167) 
			 then d_st.name + '('+ cast(d_sc.length as varchar(8))+ ')'
			 else d_st.name end
into #dev
from [CAEDBS32\VEN1].Mapper_50.dbo.syscolumns d_sc
join [CAEDBS32\VEN1].Mapper_50.dbo.sysobjects d_so on d_so.id = d_sc.id
join [CAEDBS32\VEN1].Mapper_50.dbo.systypes d_st on d_st.xtype = d_sc.xtype 
where d_so.name = @DevTableName
order by d_sc.colorder


select  'colname'=p_sc.name, p_sc.colorder,
	'coltype' = case when p_sc.xtype in (175, 239, 99, 231, 35, 167) 
			 then p_st.name + '('+ cast(p_sc.length as varchar(8))+ ')'
			 else p_st.name end
into #prod
from [CAEDBS33\VEN2].Mapper_50.dbo.syscolumns p_sc
join [CAEDBS33\VEN2].Mapper_50.dbo.sysobjects p_so on p_so.id = p_sc.id
join [CAEDBS33\VEN2].Mapper_50.dbo.systypes p_st on p_st.xtype = p_sc.xtype 
where p_so.name = @ProdTableName
order by p_sc.colorder


select 	'DevColumnName'=isnull(a.DevCol, '-'), 
	'DevColumnType'=isnull(a.d_coltype, '-'), 
	'ProdColumnName'=isnull(a.ProdCol, '-'),
	'ProdColumnType'=isnull(a.p_coltype, '-')
from (
	select  'DevCol'=d.colname, 'd_coltype'=d.coltype,
		'ProdCol'=p.colname, 'p_coltype'=p.coltype, 
		'colorder'=d.colorder
	from #dev d
	left outer join #prod p on d.colname = p.colname
	union --all
	select '-', '-', p.colname, p.coltype, p.colorder
	from #prod p
	where p.colname not in (select colname from #dev)
) a order by a.colorder

drop table #prod
drop table #dev



go
dba.stagetodbo
go

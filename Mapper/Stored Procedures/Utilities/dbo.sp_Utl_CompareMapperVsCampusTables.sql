CREATE PROCEDURE  stage.eeMapper.sp_Utl_CompareMapperVsCampusTables
			(
			@MapperTableName varchar(200), 
			@CampusTableName varchar(200)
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


Sample: exec sp_Utl_CompareMapperVsCampusTables 'camProducts', 'Products'

*******************************************************************/


select  'colname'=m_sc.name, m_sc.colorder,
	'coltype' = case when m_sc.xtype in (175, 239, 99, 231, 35, 167) 
			 then m_st.name + '('+ cast(m_sc.length as varchar(8))+ ')'
			 else m_st.name end
into #mapper
from Mapper_50..syscolumns m_sc
join Mapper_50..sysobjects m_so on m_so.id = m_sc.id
join Mapper_50..systypes m_st on m_st.xtype = m_sc.xtype 
where m_so.name = @MapperTableName
order by m_sc.colorder


select  'colname'=c_sc.name, c_sc.colorder,
	'coltype' = case when c_sc.xtype in (175, 239, 99, 231, 35, 167) 
			 then c_st.name + '('+ cast(c_sc.length as varchar(8))+ ')'
			 else c_st.name end
into #campus
from V50_Campus..syscolumns c_sc
join V50_Campus..sysobjects c_so on c_so.id = c_sc.id
join V50_Campus..systypes c_st on c_st.xtype = c_sc.xtype 
where c_so.name = @CampusTableName
order by c_sc.colorder


select 	'mapColumnName'=isnull(a.Mapper, '-'), 
	'mapColumnType'=isnull(a.m_coltype, '-'), 
	'camColumnName'=isnull(a.Campus, '-'),
	'camColumnType'=isnull(a.c_coltype, '-')
from (
	select  'Mapper'=m.colname, 'm_coltype'=m.coltype,
		'Campus'=c.colname, 'c_coltype'=c.coltype, 
		'colorder'=m.colorder
	from #mapper m
	left outer join #campus c on m.colname = c.colname
	union --all
	select '-', '-', c.colname, c.coltype, c.colorder
	from #campus c
	where c.colname not in (select colname from #mapper)
) a order by a.colorder

drop table #campus
drop table #mapper


go
dba.stagetodbo
go
